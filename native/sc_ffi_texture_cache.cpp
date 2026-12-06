#include "sc_ffi_internal.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <cstdlib>
#include <limits>
#include <mutex>
#include <stdexcept>
#include <utility>

using namespace sc::flash;
using namespace scffi;

#include "core/math/color_rgba.h"

namespace scffi {
namespace {
wk::RawImageRef to_rgba8(const wk::RawImageRef& image) {
    if (!image) return nullptr;
    if (image->depth() == wk::Image::PixelDepth::RGBA8) return image;
    auto decoded = wk::CreateRef<wk::RawImage>(image->width(), image->height(), wk::Image::PixelDepth::RGBA8);
    image->copy(*decoded);
    return decoded;
}

void unpremultiply(wk::RawImage& image) {
    if (image.depth() != wk::Image::PixelDepth::RGBA8) return;
    for (uint16_t y = 0; y < image.height(); y++) {
        for (uint16_t x = 0; x < image.width(); x++) {
            wk::ColorRGBA& pixel = image.at<wk::ColorRGBA>(x, y);
            if (pixel.a == 0) { pixel.r = pixel.g = pixel.b = 0; continue; }
            const float factor = static_cast<float>(pixel.a) / 255.f;
            pixel.r = static_cast<uint8_t>(std::clamp(pixel.r / factor, 0.f, 255.f));
            pixel.g = static_cast<uint8_t>(std::clamp(pixel.g / factor, 0.f, 255.f));
            pixel.b = static_cast<uint8_t>(std::clamp(pixel.b / factor, 0.f, 255.f));
        }
    }
}

}
void cache_textures(ScHandle* handle) {

    handle->textures.assign(handle->swf.textures.size(), nullptr);
    handle->texture_cache_state.assign(handle->swf.textures.size(), 0);
}

wk::RawImageRef ensure_texture_cache(ScHandle* handle, uint32_t texture_index) {
    if (!handle) return nullptr;
    std::lock_guard<std::mutex> cache_lock(handle->texture_cache_mutex);
    if (texture_index >= handle->textures.size() ||
        texture_index >= handle->swf.textures.size() ||
        texture_index >= handle->texture_cache_state.size()) return nullptr;
    uint8_t& state = handle->texture_cache_state[texture_index];
    if (state == 2) return handle->textures[texture_index];
    if (state == 1 || state == 3) return nullptr;

    state = 1;
    auto& source = handle->swf.textures[texture_index];
    if (!source.image()) {
        state = 3;
        return nullptr;
    }
    auto raw = to_rgba8(source.raw_image());
    if (raw) unpremultiply(*raw);
    handle->textures[texture_index] = raw;
    state = raw ? 2 : 3;
    return raw;
}

std::string sprite_command_key(const ShapeDrawBitmapCommand& command) {

    std::string key;
    key.reserve(sizeof(command.texture_index) + sizeof(uint32_t) + command.vertices.size() * sizeof(uint32_t) * 2);
    auto append = [&key](uint32_t value) {
        key.append(reinterpret_cast<const char*>(&value), sizeof(value));
    };
    append(command.texture_index);
    append(static_cast<uint32_t>(command.vertices.size()));
    for (const auto& vertex : command.vertices) {
        const int32_t u = static_cast<int32_t>(std::lround(vertex.u * 1000.f));
        const int32_t v = static_cast<int32_t>(std::lround(vertex.v * 1000.f));
        append(static_cast<uint32_t>(u));
        append(static_cast<uint32_t>(v));
    }
    return key;
}

void add_sprite_from_command(
    ScHandle* handle,
    const ShapeDrawBitmapCommand& command,
    const std::string& name,
    std::unordered_set<std::string>& seen_commands) {
    if (!seen_commands.insert(sprite_command_key(command)).second) return;
    if (command.texture_index >= handle->swf.textures.size()) return;
    SWFTexture& texture = handle->swf.textures[command.texture_index];

    auto image = texture.image();
    if (!image) return;
    const float img_w = static_cast<float>(image->width());
    const float img_h = static_cast<float>(image->height());
    if (img_w <= 0.f || img_h <= 0.f || command.vertices.empty()) return;

    float min_u = 1.f, min_v = 1.f, max_u = 0.f, max_v = 0.f;
    for (const auto& vertex : command.vertices) {
        min_u = std::min(min_u, vertex.u); min_v = std::min(min_v, vertex.v);
        max_u = std::max(max_u, vertex.u); max_v = std::max(max_v, vertex.v);
    }
    int x = std::clamp(static_cast<int>(std::floor(min_u * img_w)), 0, static_cast<int>(image->width()));
    int y = std::clamp(static_cast<int>(std::floor(min_v * img_h)), 0, static_cast<int>(image->height()));
    int x2 = std::clamp(static_cast<int>(std::ceil(max_u * img_w)), 0, static_cast<int>(image->width()));
    int y2 = std::clamp(static_cast<int>(std::ceil(max_v * img_h)), 0, static_cast<int>(image->height()));

    SpriteMeta sprite;
    sprite.name = name;
    sprite.texture_index = command.texture_index;
    sprite.x = static_cast<uint16_t>(x);
    sprite.y = static_cast<uint16_t>(y);
    sprite.width = static_cast<uint16_t>(std::max(1, x2 - x));
    sprite.height = static_cast<uint16_t>(std::max(1, y2 - y));
    handle->sprites.push_back(std::move(sprite));
}

void build_sprites(ScHandle* handle) {
    handle->sprites.clear();
    std::unordered_set<std::string> seen_commands;
    std::unordered_map<uint16_t, std::string> export_names;
    for (const ExportName& item : handle->swf.exports) {
        if (!item.name.empty()) export_names[item.id] = std::string(item.name.data(), item.name.length());
    }
    for (const Shape& shape : handle->swf.shapes) {
        std::string base = "shape_" + std::to_string(shape.id);
        auto found = export_names.find(shape.id);
        if (found != export_names.end()) base = found->second;
        uint32_t command_index = 0;
        for (const ShapeDrawBitmapCommand& command : shape.commands) {
            std::string name = base;
            if (shape.commands.size() > 1) name += "_" + std::to_string(command_index);
            add_sprite_from_command(handle, command, name, seen_commands);
            command_index++;
        }
    }
    if (handle->sprites.empty()) {
        for (uint32_t i = 0; i < handle->swf.textures.size(); i++) {
            auto image = handle->swf.textures[i].image();
            if (!image) continue;
            SpriteMeta sprite;
            sprite.name = "texture_" + std::to_string(i);
            sprite.texture_index = i;
            sprite.width = image->width();
            sprite.height = image->height();
            handle->sprites.push_back(std::move(sprite));
        }
    }
}
}

int32_t sc_sprite_count(ScHandle* handle) { return handle ? static_cast<int32_t>(handle->sprites.size()) : 0; }

const char* sc_sprite_name(ScHandle* handle, int32_t index) {
    if (!handle || index < 0 || static_cast<size_t>(index) >= handle->sprites.size()) return "";
    return handle->sprites[static_cast<size_t>(index)].name.c_str();
}

int32_t sc_sprite_width(ScHandle* handle, int32_t index) {
    return (!handle || index < 0 || static_cast<size_t>(index) >= handle->sprites.size()) ? 0 : handle->sprites[static_cast<size_t>(index)].width;
}

int32_t sc_sprite_height(ScHandle* handle, int32_t index) {
    return (!handle || index < 0 || static_cast<size_t>(index) >= handle->sprites.size()) ? 0 : handle->sprites[static_cast<size_t>(index)].height;
}

uint8_t* sc_sprite_rgba(ScHandle* handle, int32_t index, int32_t* width, int32_t* height) {
    if (width) *width = 0; if (height) *height = 0;
    if (!handle || index < 0 || static_cast<size_t>(index) >= handle->sprites.size()) return nullptr;
    const SpriteMeta& sprite = handle->sprites[static_cast<size_t>(index)];
    auto image = ensure_texture_cache(handle, sprite.texture_index);
    if (!image || image->width() == 0 || image->height() == 0) return nullptr;
    const int w = sprite.width, h = sprite.height;
    auto* pixels = static_cast<uint8_t*>(std::malloc(static_cast<size_t>(w) * h * 4));
    if (!pixels) return nullptr;
    for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
        const int sx = std::clamp(static_cast<int>(sprite.x) + x, 0, static_cast<int>(image->width()) - 1);
        const int sy = std::clamp(static_cast<int>(sprite.y) + y, 0, static_cast<int>(image->height()) - 1);
        const wk::ColorRGBA& pixel = image->at<wk::ColorRGBA>(static_cast<uint16_t>(sx), static_cast<uint16_t>(sy));
        uint8_t* dst = pixels + (static_cast<size_t>(y) * w + x) * 4;
        dst[0] = pixel.r; dst[1] = pixel.g; dst[2] = pixel.b; dst[3] = pixel.a;
    }
    if (width) *width = w; if (height) *height = h;
    return pixels;
}

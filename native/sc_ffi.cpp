#include "sc_ffi.h"

#include "flash/objects/SupercellSWF.h"
#include "core/image/raw_image.h"
#include "core/math/color_rgba.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <exception>
#include <memory>
#include <string>
#include <unordered_map>
#include <vector>

using namespace sc::flash;

namespace {

thread_local std::string g_last_error;

bool command_uv_equal(const ShapeDrawBitmapCommand& a, const ShapeDrawBitmapCommand& b) {
    if (a.texture_index != b.texture_index) return false;
    if (a.vertices.size() != b.vertices.size()) return false;
    for (uint32_t i = 0; i < a.vertices.size(); i++) {
        if (std::fabs(a.vertices[i].u - b.vertices[i].u) > 0.001f) return false;
        if (std::fabs(a.vertices[i].v - b.vertices[i].v) > 0.001f) return false;
    }
    return true;
}

wk::RawImageRef to_rgba8(const wk::RawImageRef& image) {
    if (!image) return nullptr;
    if (image->depth() == wk::Image::PixelDepth::RGBA8) return image;
    auto decoded = wk::CreateRef<wk::RawImage>(
        image->width(), image->height(), wk::Image::PixelDepth::RGBA8);
    image->copy(*decoded);
    return decoded;
}

void unpremultiply(wk::RawImage& image) {
    if (image.depth() != wk::Image::PixelDepth::RGBA8) return;
    for (uint16_t y = 0; y < image.height(); y++) {
        for (uint16_t x = 0; x < image.width(); x++) {
            wk::ColorRGBA& pixel = image.at<wk::ColorRGBA>(x, y);
            if (pixel.a == 0) {
                pixel.r = 0;
                pixel.g = 0;
                pixel.b = 0;
                continue;
            }
            const float factor = static_cast<float>(pixel.a) / 255.f;
            pixel.r = static_cast<uint8_t>(std::clamp(pixel.r / factor, 0.f, 255.f));
            pixel.g = static_cast<uint8_t>(std::clamp(pixel.g / factor, 0.f, 255.f));
            pixel.b = static_cast<uint8_t>(std::clamp(pixel.b / factor, 0.f, 255.f));
        }
    }
}

struct SpriteMeta {
    std::string name;
    uint32_t texture_index = 0;
    uint16_t x = 0;
    uint16_t y = 0;
    uint16_t width = 0;
    uint16_t height = 0;
};

}  // namespace

struct ScHandle {
    SupercellSWF swf;
    std::vector<SpriteMeta> sprites;
    std::vector<wk::RawImageRef> textures;
};

static void cache_textures(ScHandle* handle) {
    handle->textures.clear();
    handle->textures.reserve(handle->swf.textures.size());
    for (SWFTexture& texture : handle->swf.textures) {
        auto raw = to_rgba8(texture.raw_image());
        if (raw) {
            unpremultiply(*raw);
        }
        handle->textures.push_back(raw);
    }
}

static void add_sprite_from_command(
    ScHandle* handle,
    const ShapeDrawBitmapCommand& command,
    const std::string& name,
    std::vector<ShapeDrawBitmapCommand>& unique_commands) {
    auto it = std::find_if(
        unique_commands.begin(),
        unique_commands.end(),
        [&command](const ShapeDrawBitmapCommand& current) {
            return command_uv_equal(command, current);
        });
    if (!unique_commands.empty() && it != unique_commands.end()) {
        return;
    }
    unique_commands.push_back(command);

    if (command.texture_index >= handle->textures.size()) return;
    auto image = handle->textures[command.texture_index];
    if (!image) return;

    const float img_w = static_cast<float>(image->width());
    const float img_h = static_cast<float>(image->height());
    if (img_w <= 0.f || img_h <= 0.f) return;

    float min_u = 1.f;
    float min_v = 1.f;
    float max_u = 0.f;
    float max_v = 0.f;
    for (const auto& vertex : command.vertices) {
        min_u = std::min(min_u, vertex.u);
        min_v = std::min(min_v, vertex.v);
        max_u = std::max(max_u, vertex.u);
        max_v = std::max(max_v, vertex.v);
    }

    int x = static_cast<int>(std::floor(min_u * img_w));
    int y = static_cast<int>(std::floor(min_v * img_h));
    int x2 = static_cast<int>(std::ceil(max_u * img_w));
    int y2 = static_cast<int>(std::ceil(max_v * img_h));
    x = std::clamp(x, 0, static_cast<int>(image->width()));
    y = std::clamp(y, 0, static_cast<int>(image->height()));
    x2 = std::clamp(x2, 0, static_cast<int>(image->width()));
    y2 = std::clamp(y2, 0, static_cast<int>(image->height()));
    const int w = std::max(1, x2 - x);
    const int h = std::max(1, y2 - y);

    SpriteMeta sprite;
    sprite.name = name;
    sprite.texture_index = command.texture_index;
    sprite.x = static_cast<uint16_t>(x);
    sprite.y = static_cast<uint16_t>(y);
    sprite.width = static_cast<uint16_t>(w);
    sprite.height = static_cast<uint16_t>(h);
    handle->sprites.push_back(std::move(sprite));
}

static void build_sprites(ScHandle* handle) {
    handle->sprites.clear();
    std::vector<ShapeDrawBitmapCommand> unique_commands;

    std::unordered_map<uint16_t, std::string> export_names;
    for (const ExportName& export_name : handle->swf.exports) {
        if (!export_name.name.empty()) {
            export_names[export_name.id] = std::string(export_name.name.data(), export_name.name.length());
        }
    }

    for (const Shape& shape : handle->swf.shapes) {
        std::string base = "shape_" + std::to_string(shape.id);
        auto found = export_names.find(shape.id);
        if (found != export_names.end()) {
            base = found->second;
        }
        uint32_t command_index = 0;
        for (const ShapeDrawBitmapCommand& command : shape.commands) {
            std::string name = base;
            if (shape.commands.size() > 1) {
                name += "_" + std::to_string(command_index);
            }
            add_sprite_from_command(handle, command, name, unique_commands);
            command_index++;
        }
    }

    if (handle->sprites.empty()) {
        for (uint32_t i = 0; i < handle->textures.size(); i++) {
            auto image = handle->textures[i];
            if (!image) continue;
            SpriteMeta sprite;
            sprite.name = "texture_" + std::to_string(i);
            sprite.texture_index = i;
            sprite.x = 0;
            sprite.y = 0;
            sprite.width = image->width();
            sprite.height = image->height();
            handle->sprites.push_back(std::move(sprite));
        }
    }
}

ScHandle* sc_open(const char* path, const char** error) {
    if (error) *error = nullptr;
    if (!path) {
        g_last_error = "Path is null";
        if (error) *error = g_last_error.c_str();
        return nullptr;
    }

    auto handle = std::make_unique<ScHandle>();
    try {
        handle->swf.low_memory_usage_mode = true;
        handle->swf.use_low_resolution = true;
        handle->swf.load(path);
        cache_textures(handle.get());
        build_sprites(handle.get());
        return handle.release();
    } catch (const std::exception& e) {
        g_last_error = e.what();
        if (error) *error = g_last_error.c_str();
        return nullptr;
    } catch (...) {
        g_last_error = "Unknown error while loading .sc";
        if (error) *error = g_last_error.c_str();
        return nullptr;
    }
}

void sc_close(ScHandle* handle) {
    delete handle;
}

int32_t sc_sprite_count(ScHandle* handle) {
    if (!handle) return 0;
    return static_cast<int32_t>(handle->sprites.size());
}

const char* sc_sprite_name(ScHandle* handle, int32_t index) {
    if (!handle || index < 0 || static_cast<size_t>(index) >= handle->sprites.size()) {
        return "";
    }
    return handle->sprites[static_cast<size_t>(index)].name.c_str();
}

int32_t sc_sprite_width(ScHandle* handle, int32_t index) {
    if (!handle || index < 0 || static_cast<size_t>(index) >= handle->sprites.size()) {
        return 0;
    }
    return handle->sprites[static_cast<size_t>(index)].width;
}

int32_t sc_sprite_height(ScHandle* handle, int32_t index) {
    if (!handle || index < 0 || static_cast<size_t>(index) >= handle->sprites.size()) {
        return 0;
    }
    return handle->sprites[static_cast<size_t>(index)].height;
}

uint8_t* sc_sprite_rgba(ScHandle* handle, int32_t index, int32_t* width, int32_t* height) {
    if (width) *width = 0;
    if (height) *height = 0;
    if (!handle || index < 0 || static_cast<size_t>(index) >= handle->sprites.size()) {
        return nullptr;
    }

    const SpriteMeta& sprite = handle->sprites[static_cast<size_t>(index)];
    if (sprite.texture_index >= handle->textures.size()) return nullptr;
    auto image = handle->textures[sprite.texture_index];
    if (!image) return nullptr;

    const int w = sprite.width;
    const int h = sprite.height;
    if (w <= 0 || h <= 0) return nullptr;

    auto* pixels = static_cast<uint8_t*>(std::malloc(static_cast<size_t>(w) * static_cast<size_t>(h) * 4));
    if (!pixels) return nullptr;

    for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
            const int src_x = std::min(static_cast<int>(sprite.x) + x, static_cast<int>(image->width()) - 1);
            const int src_y = std::min(static_cast<int>(sprite.y) + y, static_cast<int>(image->height()) - 1);
            const wk::ColorRGBA& pixel = image->at<wk::ColorRGBA>(
                static_cast<uint16_t>(std::max(src_x, 0)),
                static_cast<uint16_t>(std::max(src_y, 0)));
            uint8_t* dst = pixels + (static_cast<size_t>(y) * static_cast<size_t>(w) + static_cast<size_t>(x)) * 4;
            dst[0] = pixel.r;
            dst[1] = pixel.g;
            dst[2] = pixel.b;
            dst[3] = pixel.a;
        }
    }

    if (width) *width = w;
    if (height) *height = h;
    return pixels;
}

void sc_free(void* ptr) {
    std::free(ptr);
}

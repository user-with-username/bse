#include "sc_ffi_internal.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <cstdlib>
#include <limits>
#include <stdexcept>
#include <utility>

using namespace sc::flash;
using namespace scffi;

namespace scffi {
void compact_unreferenced_textures(ScHandle* h) {
    if (!h || h->swf.textures.size() != h->textures.size() ||
        h->texture_cache_state.size() != h->textures.size()) return;
    const size_t count = h->swf.textures.size();
    if (count == 0) return;

    std::vector<uint8_t> used(count, 0);
    for (const Shape& shape : h->swf.shapes) {
        for (const ShapeDrawBitmapCommand& command : shape.commands) {
            if (command.texture_index < count) used[command.texture_index] = 1;
        }
    }

    std::vector<int32_t> remap(count, -1);
    size_t write_index = 0;
    for (size_t read_index = 0; read_index < count; ++read_index) {
        if (!used[read_index]) continue;
        remap[read_index] = static_cast<int32_t>(write_index);
        if (write_index != read_index) {
            h->swf.textures[write_index] = std::move(h->swf.textures[read_index]);
            h->textures[write_index] = std::move(h->textures[read_index]);
            h->texture_cache_state[write_index] = h->texture_cache_state[read_index];
        }
        ++write_index;
    }

    if (write_index == count) return;
    h->swf.textures.erase(
        h->swf.textures.begin() + static_cast<std::ptrdiff_t>(write_index),
        h->swf.textures.end());
    h->textures.erase(
        h->textures.begin() + static_cast<std::ptrdiff_t>(write_index),
        h->textures.end());
    h->texture_cache_state.erase(
        h->texture_cache_state.begin() + static_cast<std::ptrdiff_t>(write_index),
        h->texture_cache_state.end());

    for (Shape& shape : h->swf.shapes) {
        for (ShapeDrawBitmapCommand& command : shape.commands) {
            if (command.texture_index < remap.size() && remap[command.texture_index] >= 0) {
                command.texture_index = static_cast<uint32_t>(remap[command.texture_index]);
            }
        }
    }
    h->sprites.erase(
        std::remove_if(h->sprites.begin(), h->sprites.end(), [&remap](SpriteMeta& sprite) {
            if (sprite.texture_index >= remap.size() || remap[sprite.texture_index] < 0) return true;
            sprite.texture_index = static_cast<uint32_t>(remap[sprite.texture_index]);
            return false;
        }),
        h->sprites.end());
}

uint32_t append_solid_texture(ScHandle* h, const uint8_t* rgba) {
    if (!h || !rgba) throw std::runtime_error("Invalid solid Shape texture");
    compact_unreferenced_textures(h);

    const size_t reusable_count = std::min<size_t>(
        h->textures.size(), static_cast<size_t>(h->swf.textures.size()));
    for (size_t i = 0; i < reusable_count && i < std::numeric_limits<uint8_t>::max(); ++i) {
        auto source = h->swf.textures[i].raw_image();
        if (!source || source->width() != 32 || source->height() != 32) continue;
        const auto candidate = ensure_texture_cache(h, static_cast<uint32_t>(i));
        if (!candidate || candidate->depth() != wk::Image::PixelDepth::RGBA8) continue;
        bool uniform = true;
        for (uint32_t y = 0; y < 32 && uniform; ++y) {
            for (uint32_t x = 0; x < 32; ++x) {
                const auto& pixel = candidate->at<wk::ColorRGBA>(x, y);
                if (pixel.r != rgba[0] || pixel.g != rgba[1] ||
                    pixel.b != rgba[2] || pixel.a != rgba[3]) {
                    uniform = false;
                    break;
                }
            }
        }
        if (uniform) return static_cast<uint32_t>(i);
    }

    if (h->swf.textures.size() >= std::numeric_limits<uint8_t>::max()) {
        throw std::runtime_error("The SC file has no free texture slots for another vector fill");
    }

    h->swf.textures.reserve(h->swf.textures.size() + 1);
    h->textures.reserve(h->textures.size() + 1);

    auto image = wk::CreateRef<wk::RawImage>(32, 32, wk::Image::PixelDepth::RGBA8);
    for (uint32_t y = 0; y < 32; ++y) {
        for (uint32_t x = 0; x < 32; ++x) {
            auto& pixel = image->at<wk::ColorRGBA>(x, y);
            pixel.r = rgba[0];
            pixel.g = rgba[1];
            pixel.b = rgba[2];
            pixel.a = rgba[3];
        }
    }
    const uint32_t texture_index = static_cast<uint32_t>(h->swf.textures.size());
    SWFTexture& texture = h->swf.textures.emplace_back();
    texture.load_from_image(*image);
    h->textures.push_back(image);
    h->texture_cache_state.push_back(2);
    return texture_index;
}
}

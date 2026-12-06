#include "sc_ffi_internal.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <limits>
#include <memory>
#include <mutex>
#include <stdexcept>
#include <string>
#include <thread>
#include <unordered_map>
#include <unordered_set>
#include <utility>
#include <vector>

using namespace sc::flash;
using namespace scffi;

int32_t sc_replace_shape_bitmap(ScHandle* h, int32_t symbol_id, const uint8_t* rgba,
                                int32_t width, int32_t height) {
    if (!h || symbol_id < 0 || symbol_id > 0xFFFF || !rgba || width <= 0 || height <= 0 ||
        width > 4096 || height > 4096 ||
        static_cast<uint64_t>(width) * static_cast<uint64_t>(height) > 16000000ULL) {
        g_last_error = "Invalid image data or Shape ID";
        return 0;
    }

    Shape* shape = get_shape_by_id(h, static_cast<uint16_t>(symbol_id));
    if (!shape) {
        g_last_error = "The selected symbol is not a Shape";
        return 0;
    }

    try {

        float min_x = std::numeric_limits<float>::max();
        float min_y = std::numeric_limits<float>::max();
        float max_x = std::numeric_limits<float>::lowest();
        float max_y = std::numeric_limits<float>::lowest();
        bool has_vertex = false;
        for (const ShapeDrawBitmapCommand& old_command : shape->commands) {
            for (const ShapeDrawBitmapCommandVertex& vertex : old_command.vertices) {
                if (!std::isfinite(vertex.x) || !std::isfinite(vertex.y)) continue;
                min_x = std::min(min_x, vertex.x);
                min_y = std::min(min_y, vertex.y);
                max_x = std::max(max_x, vertex.x);
                max_y = std::max(max_y, vertex.y);
                has_vertex = true;
            }
        }
        if (!has_vertex || max_x - min_x <= 0.001f || max_y - min_y <= 0.001f) {
            min_x = 0.f;
            min_y = 0.f;
            max_x = static_cast<float>(width);
            max_y = static_cast<float>(height);
        }

        const std::string symbol_name = export_name(h, static_cast<uint16_t>(symbol_id), "shape_");
        const bool has_existing_sprite = std::any_of(h->sprites.begin(), h->sprites.end(), [&symbol_name](const SpriteMeta& item) {
            return item.name == symbol_name;
        });
        SpriteMeta replacement_sprite{symbol_name, 0, 0, 0,
                                       static_cast<uint16_t>(width), static_cast<uint16_t>(height)};

        h->swf.textures.reserve(h->swf.textures.size() + 1);
        h->textures.reserve(h->textures.size() + 1);
        h->sprites.reserve(h->sprites.size() + (has_existing_sprite ? 0u : 1u));
        auto existing_sprite = std::find_if(h->sprites.begin(), h->sprites.end(), [&symbol_name](const SpriteMeta& item) {
            return item.name == symbol_name;
        });
        shape->commands.reserve(1);

        auto image = wk::CreateRef<wk::RawImage>(static_cast<uint16_t>(width),
                                                  static_cast<uint16_t>(height),
                                                  wk::Image::PixelDepth::RGBA8);
        for (int32_t y = 0; y < height; ++y) {
            for (int32_t x = 0; x < width; ++x) {
                const uint8_t* src = rgba + (static_cast<size_t>(y) * width + x) * 4;
                auto& dst = image->at<wk::ColorRGBA>(static_cast<uint16_t>(x), static_cast<uint16_t>(y));
                dst.r = src[0];
                dst.g = src[1];
                dst.b = src[2];
                dst.a = src[3];
            }
        }

        const uint32_t texture_index = static_cast<uint32_t>(h->swf.textures.size());
        SWFTexture& texture = h->swf.textures.emplace_back();
        texture.load_from_image(*image);
        configure_import_texture_compression();

        texture.encoding(SWFTexture::TextureEncoding::KhronosTexture);
        h->textures.push_back(image);
        h->texture_cache_state.push_back(2);

        ShapeDrawBitmapCommand replacement;
        replacement.texture_index = texture_index;
        replacement.type = h->is_sc2 ? TriangulatorFunction::Strip : TriangulatorFunction::Fan;
        replacement.vertices.reserve(4);
        replacement.vertices.emplace_back(ShapeDrawBitmapCommandVertex{min_x, min_y, 0.f, 0.f});
        replacement.vertices.emplace_back(ShapeDrawBitmapCommandVertex{max_x, min_y, 1.f, 0.f});
        replacement.vertices.emplace_back(ShapeDrawBitmapCommandVertex{max_x, max_y, 1.f, 1.f});
        replacement.vertices.emplace_back(ShapeDrawBitmapCommandVertex{min_x, max_y, 0.f, 1.f});
        if (h->is_sc2) replacement.sort_advanced_vertices(true);

        shape->commands.clear();
        shape->commands.emplace_back(std::move(replacement));

        if (existing_sprite != h->sprites.end()) {
            existing_sprite->texture_index = texture_index;
            existing_sprite->x = 0;
            existing_sprite->y = 0;
            existing_sprite->width = static_cast<uint16_t>(width);
            existing_sprite->height = static_cast<uint16_t>(height);
        } else {
            replacement_sprite.texture_index = texture_index;
            h->sprites.push_back(std::move(replacement_sprite));
        }

        compact_unreferenced_textures(h);
        h->stage_bounds.clear();
        return 1;
    } catch (const std::exception& e) {
        g_last_error = e.what();
        return 0;
    } catch (...) {
        g_last_error = "Could not replace Shape contents with image";
        return 0;
    }
}

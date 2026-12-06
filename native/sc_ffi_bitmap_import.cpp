#include "sc_ffi_render_internal.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <cstdlib>
#include <limits>
#include <stdexcept>
#include <utility>

using namespace sc::flash;
using namespace scffi;

int32_t sc_create_movieclip(ScHandle* h, const char* name) {
    if (!h || h->swf.movieclips.size() >= 0xFFFF) return -1;
    try {
        const uint16_t next_id = next_display_object_id(h->swf);
        MovieClip& clip = h->swf.movieclips.emplace_back();
        clip.id = next_id;
        clip.frame_rate = 24;
        clip.frames.emplace_back();
        const std::string requested = name && *name ? name : (std::string("MovieClip_") + std::to_string(next_id));
        const std::string clip_name = unique_export_name(h->swf, requested);
        h->swf.CreateExportName(make_limited_swf_string(clip_name.c_str()), next_id);

        rebuild_symbol_indices(h);
        invalidate_frame_range_cache();
        return static_cast<int32_t>(next_id);
    } catch (const std::exception& e) {
        g_last_error = e.what();
        return -1;
    } catch (...) {
        g_last_error = "Could not create MovieClip";
        return -1;
    }
}

int32_t sc_import_bitmap(ScHandle* h, int32_t ci, int32_t fi, const uint8_t* rgba,
                         int32_t width, int32_t height, const char* name, int32_t replace_layer_index) {
    auto* clip = get_clip(h, ci);
    if (!h || !clip || !rgba || width <= 0 || height <= 0 || width > 4096 || height > 4096 ||
        static_cast<uint64_t>(width) * static_cast<uint64_t>(height) > 16000000ULL ||
        replace_layer_index < -1 || (replace_layer_index >= 0 && static_cast<size_t>(replace_layer_index) >= clip->childrens.size())) return -1;
    size_t initial_offset = 0, initial_count = 0;
    if (!frame_range(*clip, fi, initial_offset, initial_count) ||
        (replace_layer_index < 0 && (clip->childrens.size() >= 0xFFFF || initial_count >= 0xFFFF))) return -1;
    try {
        compact_unreferenced_textures(h);
        uint32_t max_id = 0;
        for (const auto& item : h->swf.shapes) max_id = std::max<uint32_t>(max_id, item.id);
        for (const auto& item : h->swf.movieclips) max_id = std::max<uint32_t>(max_id, item.id);
        for (const auto& item : h->swf.textfields) max_id = std::max<uint32_t>(max_id, item.id);
        for (const auto& item : h->swf.movieclip_modifiers) max_id = std::max<uint32_t>(max_id, item.id);
        if (max_id >= 0xFFFE) return -1;
        const uint16_t next_id = static_cast<uint16_t>(max_id + 1);

        h->swf.textures.reserve(h->swf.textures.size() + 1);
        h->swf.shapes.reserve(h->swf.shapes.size() + 1);
        h->textures.reserve(h->textures.size() + 1);
        h->sprites.reserve(h->sprites.size() + 1);
        if (replace_layer_index < 0) {
            clip->childrens.reserve(clip->childrens.size() + 1);
            clip->frame_elements.reserve(clip->frame_elements.size() + 1);
        }

        auto image = wk::CreateRef<wk::RawImage>(static_cast<uint16_t>(width), static_cast<uint16_t>(height), wk::Image::PixelDepth::RGBA8);
        for (int32_t y = 0; y < height; ++y) {
            for (int32_t x = 0; x < width; ++x) {
                const uint8_t* src = rgba + (static_cast<size_t>(y) * width + x) * 4;
                auto& dst = image->at<wk::ColorRGBA>(static_cast<uint16_t>(x), static_cast<uint16_t>(y));
                dst.r = src[0]; dst.g = src[1]; dst.b = src[2]; dst.a = src[3];
            }
        }
        const uint32_t texture_index = static_cast<uint32_t>(h->swf.textures.size());
        SWFTexture& texture = h->swf.textures.emplace_back();
        texture.load_from_image(*image);
        configure_import_texture_compression();

        texture.encoding(SWFTexture::TextureEncoding::KhronosTexture);
        h->textures.push_back(image);
        h->texture_cache_state.push_back(2);

        Shape& shape = h->swf.shapes.emplace_back();
        shape.id = next_id;
        auto& command = shape.commands.emplace_back();
        command.texture_index = texture_index;

        command.type = h->is_sc2 ? TriangulatorFunction::Strip : TriangulatorFunction::Fan;
        command.vertices.emplace_back(ShapeDrawBitmapCommandVertex{0.f, 0.f, 0.f, 0.f});
        command.vertices.emplace_back(ShapeDrawBitmapCommandVertex{static_cast<float>(width), 0.f, 1.f, 0.f});
        command.vertices.emplace_back(ShapeDrawBitmapCommandVertex{static_cast<float>(width), static_cast<float>(height), 1.f, 1.f});
        command.vertices.emplace_back(ShapeDrawBitmapCommandVertex{0.f, static_cast<float>(height), 0.f, 1.f});
        if (h->is_sc2) command.sort_advanced_vertices(true);
        const std::string fallback = name && *name ? name : (std::string("Imported_") + std::to_string(next_id));
        const std::string symbol_name = unique_export_name(h->swf, fallback);
        h->swf.CreateExportName(make_limited_swf_string(symbol_name.c_str()), next_id);

        if (replace_layer_index >= 0) {

            clip->childrens[static_cast<size_t>(replace_layer_index)].id = next_id;
        } else {
            DisplayObjectInstance instance{};
            instance.id = next_id;
            instance.name = make_limited_swf_string(symbol_name.c_str());
            clip->childrens.emplace_back(instance);
            MovieClipFrameElement element{};
            element.instance_index = static_cast<uint16_t>(clip->childrens.size() - 1);
            element.matrix_index = 0xFFFF;
            element.colorTransform_index = 0xFFFF;
            clip->frame_elements.insert(clip->frame_elements.begin() + static_cast<std::ptrdiff_t>(initial_offset + initial_count), element);
            clip->frames[static_cast<size_t>(fi)].elements_count++;
            invalidate_frame_range_cache();
        }
        h->owned_matrix_keys.clear();

        rebuild_symbol_indices(h);
        if (replace_layer_index < 0) {
            scffi::render::center_layer_on_stage(
                h, ci, fi, static_cast<int32_t>(clip->childrens.size() - 1));
        }

        SpriteMeta sprite;
        sprite.name = symbol_name;
        sprite.texture_index = texture_index;
        sprite.width = static_cast<uint16_t>(width);
        sprite.height = static_cast<uint16_t>(height);
        h->sprites.push_back(std::move(sprite));
        rebuild_symbol_indices(h);
        scffi::clear_cached_render_scenes(h);
        return static_cast<int32_t>(next_id);
    } catch (const std::exception& e) {
        g_last_error = e.what();
        return -1;
    } catch (...) {
        g_last_error = "Could not import bitmap";
        return -1;
    }
}

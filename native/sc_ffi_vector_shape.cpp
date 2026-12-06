#include "sc_ffi_render_internal.h"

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

int32_t sc_create_vector_shape(ScHandle* h, int32_t ci, int32_t fi, const float* triangle_xy,
                               int32_t vertex_count, const uint8_t* rgba, const char* name,
                               int32_t replace_layer_index) {
    auto* clip = get_clip(h, ci);
    if (!h || !clip || replace_layer_index < -1 ||
        (replace_layer_index >= 0 && static_cast<size_t>(replace_layer_index) >= clip->childrens.size())) return -1;
    if (!valid_vector_mesh(triangle_xy, vertex_count, rgba, h->is_sc2)) {
        g_last_error = h->is_sc2
            ? "Vector Shape mesh contains invalid or degenerate triangles"
            : "Vector Shape has triangles too small for SC1 twip precision";
        return -1;
    }
    size_t initial_offset = 0, initial_count = 0;
    if (!frame_range(*clip, fi, initial_offset, initial_count) ||
        (replace_layer_index < 0 && (clip->childrens.size() >= 0xFFFF || initial_count >= 0xFFFF))) return -1;
    try {
        uint32_t max_id = 0;
        for (const auto& item : h->swf.shapes) max_id = std::max<uint32_t>(max_id, item.id);
        for (const auto& item : h->swf.movieclips) max_id = std::max<uint32_t>(max_id, item.id);
        for (const auto& item : h->swf.textfields) max_id = std::max<uint32_t>(max_id, item.id);
        for (const auto& item : h->swf.movieclip_modifiers) max_id = std::max<uint32_t>(max_id, item.id);
        if (max_id >= 0xFFFE) return -1;
        const uint16_t next_id = static_cast<uint16_t>(max_id + 1);

        h->swf.shapes.reserve(h->swf.shapes.size() + 1);
        h->sprites.reserve(h->sprites.size() + 1);
        if (replace_layer_index < 0) {
            clip->childrens.reserve(clip->childrens.size() + 1);
            clip->frame_elements.reserve(clip->frame_elements.size() + 1);
        }
        const uint32_t texture_index = append_solid_texture(h, rgba);
        Shape& shape = h->swf.shapes.emplace_back();
        shape.id = next_id;
        write_vector_mesh(shape, texture_index, triangle_xy, vertex_count, h->is_sc2);

        const std::string fallback = name && *name ? name : (std::string("VectorShape_") + std::to_string(next_id));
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
            clip->frame_elements.insert(
                clip->frame_elements.begin() + static_cast<std::ptrdiff_t>(initial_offset + initial_count), element);
            clip->frames[static_cast<size_t>(fi)].elements_count++;
            invalidate_frame_range_cache();
        }

        h->sprites.push_back(SpriteMeta{symbol_name, texture_index, 16, 16, 1, 1});
        h->owned_matrix_keys.clear();

        rebuild_symbol_indices(h);
        if (replace_layer_index < 0) {
            scffi::render::center_layer_on_stage(
                h, ci, fi, static_cast<int32_t>(clip->childrens.size() - 1));
        }
        clear_cached_render_scenes(h);
        return static_cast<int32_t>(next_id);
    } catch (const std::exception& e) {
        g_last_error = e.what();
        return -1;
    } catch (...) {
        g_last_error = "Could not create vector Shape";
        return -1;
    }
}

int32_t sc_update_vector_shape(ScHandle* h, int32_t symbol_id, const float* triangle_xy,
                               int32_t vertex_count, const uint8_t* rgba) {
    if (!h || symbol_id < 0 || symbol_id > 0xFFFF) return 0;
    if (!valid_vector_mesh(triangle_xy, vertex_count, rgba, h->is_sc2)) {
        g_last_error = h->is_sc2
            ? "Vector Shape mesh contains invalid or degenerate triangles"
            : "Vector Shape has triangles too small for SC1 twip precision";
        return 0;
    }
    Shape* shape = get_shape_by_id(h, static_cast<uint16_t>(symbol_id));
    if (!shape) return 0;
    try {
        const std::string symbol_name = export_name(h, static_cast<uint16_t>(symbol_id), "shape_");
        h->sprites.erase(
            std::remove_if(h->sprites.begin(), h->sprites.end(), [&symbol_name](const SpriteMeta& sprite) {
                return sprite.name == symbol_name;
            }),
            h->sprites.end());
        h->sprites.reserve(h->sprites.size() + 1);
        const uint32_t texture_index = append_solid_texture(h, rgba);
        write_vector_mesh(*shape, texture_index, triangle_xy, vertex_count, h->is_sc2);
        h->sprites.push_back(SpriteMeta{symbol_name, texture_index, 16, 16, 1, 1});
        compact_unreferenced_textures(h);
        clear_cached_render_scenes(h);
        return 1;
    } catch (const std::exception& e) {
        g_last_error = e.what();
        return 0;
    } catch (...) {
        g_last_error = "Could not update vector Shape";
        return 0;
    }
}

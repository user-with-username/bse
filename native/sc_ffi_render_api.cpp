#include "sc_ffi_render_internal.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <limits>

using namespace sc::flash;
using namespace scffi;
using namespace scffi::render;

namespace {
uint8_t* render_frame_rgba_impl(ScHandle* h, int32_t ci, int32_t fi, int32_t max_dimension,
                                int32_t layer_filter_mode, int32_t layer_filter_index,
                                int32_t* width, int32_t* height, float* pixels_per_scene_unit,
                                float* scene_origin_x, float* scene_origin_y, int32_t* diagnostics8) {
    if (width) *width = 0;
    if (height) *height = 0;
    if (pixels_per_scene_unit) *pixels_per_scene_unit = 1.f;
    if (scene_origin_x) *scene_origin_x = 0.f;
    if (scene_origin_y) *scene_origin_y = 0.f;
    if (diagnostics8) std::fill(diagnostics8, diagnostics8 + 8, 0);
    auto* clip = get_clip(h, ci);
    if (!clip || clip->frames.empty() || fi < 0 || static_cast<size_t>(fi) >= clip->frames.size()) return nullptr;
    try {
        Renderer renderer{h};
        uint64_t cache_generation = 0;
        {
            std::lock_guard<std::mutex> lock(h->render_scene_cache_mutex);
            cache_generation = h->render_scene_cache_generation;
        }
        if (layer_filter_mode != 0 && layer_filter_index >= 0) {

            collect_clip(renderer, *clip, fi, identity_matrix(), nullptr, 0,
                         -1, -1, layer_filter_mode, layer_filter_index);
        } else if (!restore_cached_render_scene(h, ci, fi, renderer)) {
            collect_clip(renderer, *clip, fi, identity_matrix(), nullptr, 0);

            store_cached_render_scene(h, ci, fi, renderer, cache_generation);
        }
        const auto& resolved_triangles = renderer.resolved_triangles();
        const auto& resolved_masks = renderer.resolved_masks();
        const bool current_has_geometry = !resolved_triangles.empty();
        const bool current_bounds_invalid = current_has_geometry &&
            (renderer.min_x >= renderer.max_x || renderer.min_y >= renderer.max_y ||
             !std::isfinite(renderer.min_x) || !std::isfinite(renderer.min_y) ||
             !std::isfinite(renderer.max_x) || !std::isfinite(renderer.max_y));
        if (current_bounds_invalid) {
            renderer.diagnostics[4]++;
            if (diagnostics8) std::copy(std::begin(renderer.diagnostics), std::end(renderer.diagnostics), diagnostics8);
            return nullptr;
        }
        auto bounds_it = h->stage_bounds.find(ci);
        if (bounds_it == h->stage_bounds.end()) {
            bounds_it = h->stage_bounds.emplace(ci, calculate_stage_bounds(h, *clip)).first;
        }
        SceneBounds stable_bounds = bounds_it->second;

        if (!stable_bounds.valid) {
            stable_bounds = calculate_stage_bounds(h, *clip, fi);
            bounds_it->second = stable_bounds;
        }

        if (!stable_bounds.valid && !current_has_geometry) {
            if (diagnostics8) std::copy(std::begin(renderer.diagnostics), std::end(renderer.diagnostics), diagnostics8);
            return nullptr;
        }
        const float scene_min_x = stable_bounds.valid ? stable_bounds.min_x : renderer.min_x;
        const float scene_min_y = stable_bounds.valid ? stable_bounds.min_y : renderer.min_y;
        const float scene_max_x = stable_bounds.valid ? stable_bounds.max_x : renderer.max_x;
        const float scene_max_y = stable_bounds.valid ? stable_bounds.max_y : renderer.max_y;
        const float span_x = std::max(1.f, scene_max_x - scene_min_x);
        const float span_y = std::max(1.f, scene_max_y - scene_min_y);
        const int limit = std::clamp(max_dimension, 64, 4096);

        float scale = static_cast<float>(limit) / std::max(span_x, span_y);

        constexpr size_t kMaxMaskRasterBytes = 96u * 1024u * 1024u;
        if (!resolved_masks.empty()) {
            const double max_mask_pixels = static_cast<double>(kMaxMaskRasterBytes) /
                static_cast<double>(resolved_masks.size());
            const double desired_pixels = static_cast<double>(span_x) * span_y * scale * scale;
            if (desired_pixels > max_mask_pixels && max_mask_pixels > 0.0) {
                scale = std::min(scale, static_cast<float>(std::sqrt(
                    max_mask_pixels / (static_cast<double>(span_x) * span_y))));
            }
        }
        if (pixels_per_scene_unit) *pixels_per_scene_unit = scale;
        if (scene_origin_x) *scene_origin_x = scene_min_x;
        if (scene_origin_y) *scene_origin_y = scene_min_y;
        const int w = std::clamp(static_cast<int>(std::ceil(span_x * scale)), 1, limit);
        const int hh = std::clamp(static_cast<int>(std::ceil(span_y * scale)), 1, limit);
        auto* output = static_cast<uint8_t*>(std::calloc(static_cast<size_t>(w) * hh, 4));
        if (!output) {
            if (diagnostics8) diagnostics8[6] = 1;
            return nullptr;
        }
        std::vector<std::vector<uint8_t>> mask_alpha;
        mask_alpha.resize(resolved_masks.size());
        for (size_t mask_index = 0; mask_index < resolved_masks.size(); ++mask_index) {
            auto& alpha = mask_alpha[mask_index];
            alpha.assign(static_cast<size_t>(w) * hh, 0);
            for (const RenderTriangle& triangle : resolved_masks[mask_index].triangles) {
                const std::vector<uint8_t>* parent_mask = nullptr;
                if (triangle.mask_index >= 0 && static_cast<size_t>(triangle.mask_index) < mask_alpha.size() &&
                    static_cast<size_t>(triangle.mask_index) < mask_index) {
                    parent_mask = &mask_alpha[static_cast<size_t>(triangle.mask_index)];
                }
                raster_triangle_alpha(alpha.data(), w, hh, scale, scene_min_x, scene_min_y, triangle, parent_mask);
            }
        }
        for (const auto& triangle : resolved_triangles) {
            const std::vector<uint8_t>* mask = nullptr;
            if (triangle.mask_index >= 0 && static_cast<size_t>(triangle.mask_index) < mask_alpha.size()) {
                mask = &mask_alpha[static_cast<size_t>(triangle.mask_index)];
            }
            raster_triangle(output, w, hh, scale, scene_min_x, scene_min_y, triangle, mask);
        }

        if (diagnostics8) std::copy(std::begin(renderer.diagnostics), std::end(renderer.diagnostics), diagnostics8);
        if (width) *width = w;
        if (height) *height = hh;
        return output;
    } catch (...) {
        if (diagnostics8) diagnostics8[6] = 1;
        return nullptr;
    }
}

}

uint8_t* sc_render_frame_rgba(ScHandle* h, int32_t ci, int32_t fi, int32_t max_dimension,
                              int32_t* width, int32_t* height, float* pixels_per_scene_unit,
                              float* scene_origin_x, float* scene_origin_y, int32_t* diagnostics8) {
    return render_frame_rgba_impl(h, ci, fi, max_dimension, 0, -1, width, height,
                                  pixels_per_scene_unit, scene_origin_x, scene_origin_y, diagnostics8);
}

uint8_t* sc_render_frame_rgba_excluding_layer(ScHandle* h, int32_t ci, int32_t fi,
                                              int32_t excluded_layer_index, int32_t max_dimension,
                                              int32_t* width, int32_t* height, float* pixels_per_scene_unit,
                                              float* scene_origin_x, float* scene_origin_y, int32_t* diagnostics8) {
    return render_frame_rgba_impl(h, ci, fi, max_dimension, 1, excluded_layer_index, width, height,
                                  pixels_per_scene_unit, scene_origin_x, scene_origin_y, diagnostics8);
}

uint8_t* sc_render_frame_rgba_only_layer(ScHandle* h, int32_t ci, int32_t fi,
                                         int32_t only_layer_index, int32_t max_dimension,
                                         int32_t* width, int32_t* height, float* pixels_per_scene_unit,
                                         float* scene_origin_x, float* scene_origin_y, int32_t* diagnostics8) {
    return render_frame_rgba_impl(h, ci, fi, max_dimension, 2, only_layer_index, width, height,
                                  pixels_per_scene_unit, scene_origin_x, scene_origin_y, diagnostics8);
}

namespace {
bool resolve_scene_for_auxiliary_data(ScHandle* handle, int32_t clip_index, int32_t frame_index, Renderer& renderer) {
    auto* clip = get_clip(handle, clip_index);
    if (!clip || clip->frames.empty() || frame_index < 0 || static_cast<size_t>(frame_index) >= clip->frames.size()) return false;
    uint64_t cache_generation = 0;
    {
        std::lock_guard<std::mutex> lock(handle->render_scene_cache_mutex);
        cache_generation = handle->render_scene_cache_generation;
    }
    if (!restore_cached_render_scene(handle, clip_index, frame_index, renderer)) {
        collect_clip(renderer, *clip, frame_index, identity_matrix(), nullptr, 0);
        store_cached_render_scene(handle, clip_index, frame_index, renderer, cache_generation);
    }
    return true;
}

size_t mask_triangle_count(const std::vector<RenderMask>& masks) {
    size_t count = 0;
    for (const RenderMask& mask : masks) count += mask.triangles.size();
    return count;
}
}

int32_t sc_render_mask_count(ScHandle* handle, int32_t clip_index, int32_t frame_index) {
    if (!handle) return -1;
    try {
        Renderer renderer{handle};
        if (!resolve_scene_for_auxiliary_data(handle, clip_index, frame_index, renderer)) return -1;
        const size_t count = renderer.resolved_masks().size();
        return count > static_cast<size_t>(std::numeric_limits<int32_t>::max())
            ? -1 : static_cast<int32_t>(count);
    } catch (...) {
        return -1;
    }
}

int32_t sc_render_mask_triangle_count(ScHandle* handle, int32_t clip_index, int32_t frame_index) {
    if (!handle) return -1;
    try {
        Renderer renderer{handle};
        if (!resolve_scene_for_auxiliary_data(handle, clip_index, frame_index, renderer)) return -1;
        const size_t count = mask_triangle_count(renderer.resolved_masks());
        return count > static_cast<size_t>(std::numeric_limits<int32_t>::max())
            ? -1 : static_cast<int32_t>(count);
    } catch (...) {
        return -1;
    }
}

int32_t sc_render_mask_triangles_copy(ScHandle* handle, int32_t clip_index, int32_t frame_index,
                                      int32_t capacity, float* triangles7) {
    if (!handle || capacity < 0) return -1;
    try {
        Renderer renderer{handle};
        if (!resolve_scene_for_auxiliary_data(handle, clip_index, frame_index, renderer)) return -1;
        const auto& masks = renderer.resolved_masks();
        const size_t count = mask_triangle_count(masks);
        if (count > static_cast<size_t>(capacity) || (count > 0 && !triangles7)) return -2;
        size_t output_index = 0;
        for (size_t mask_index = 0; mask_index < masks.size(); ++mask_index) {
            for (const RenderTriangle& triangle : masks[mask_index].triangles) {
                float* record = triangles7 + output_index * 7;
                record[0] = static_cast<float>(mask_index);
                record[1] = triangle.p[0].x;
                record[2] = triangle.p[0].y;
                record[3] = triangle.p[1].x;
                record[4] = triangle.p[1].y;
                record[5] = triangle.p[2].x;
                record[6] = triangle.p[2].y;
                ++output_index;
            }
        }
        return static_cast<int32_t>(count);
    } catch (...) {
        return -1;
    }
}

namespace scffi {
void clear_cached_render_scenes(ScHandle* handle) {
    render::clear_cached_render_scenes(handle);
}
void warmup_document_first_clip(ScHandle* handle) {
    if (!handle) return;
    if (handle->swf.movieclips.empty()) return;
    MovieClip& first_clip = handle->swf.movieclips.front();
    if (first_clip.frames.empty()) return;
    render::Renderer warmup{handle};
    render::collect_clip(warmup, first_clip, 0, identity_matrix(), nullptr, 0);
    handle->stage_bounds.emplace(0, render::calculate_stage_bounds(handle, first_clip));
}
}

void sc_render_scene_cache_clear(ScHandle* handle) {
    scffi::clear_cached_render_scenes(handle);
}

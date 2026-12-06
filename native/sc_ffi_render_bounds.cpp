#include "sc_ffi_render_internal.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstring>
#include <limits>
#include <memory>
#include <mutex>
#include <utility>
#include <unordered_map>
#include <unordered_set>

namespace scffi::render {
using namespace sc::flash;
using namespace scffi;

void include_bounds_point(SceneBounds& bounds, float x, float y) {
    if (!std::isfinite(x) || !std::isfinite(y)) return;
    if (!bounds.valid) {
        bounds.min_x = bounds.max_x = x;
        bounds.min_y = bounds.max_y = y;
        bounds.valid = true;
        return;
    }
    bounds.min_x = std::min(bounds.min_x, x);
    bounds.min_y = std::min(bounds.min_y, y);
    bounds.max_x = std::max(bounds.max_x, x);
    bounds.max_y = std::max(bounds.max_y, y);
}

void collect_movieclip_bounds(ScHandle* handle, MovieClip& clip, int32_t frame_index,
                              const Matrix2D& parent, SceneBounds& bounds, int depth);

void collect_symbol_bounds(ScHandle* handle, uint16_t id, int32_t frame_index,
                           const Matrix2D& matrix, SceneBounds& bounds, int depth) {
    if (depth > kMaxMovieClipNestingDepth) return;
    if (Shape* shape = get_shape_by_id(handle, id)) {
        for (const ShapeDrawBitmapCommand& command : shape->commands) {
            for (const ShapeDrawBitmapCommandVertex& vertex : command.vertices) {
                const RenderVertex point = transform_vertex(vertex, matrix);
                include_bounds_point(bounds, point.x, point.y);
            }
        }
        return;
    }
    if (TextField* field = get_text_field_by_id(handle, id)) {
        constexpr float twip_to_scene = 0.05f;
        const float left = std::min(field->left, field->right) * twip_to_scene;
        const float right = std::max(field->left, field->right) * twip_to_scene;
        const float top = std::min(field->top, field->bottom) * twip_to_scene;
        const float bottom = std::max(field->top, field->bottom) * twip_to_scene;
        const float xs[4] = {left, right, right, left};
        const float ys[4] = {top, top, bottom, bottom};
        for (int i = 0; i < 4; ++i) {
            include_bounds_point(bounds,
                matrix.a * xs[i] + matrix.c * ys[i] + matrix.tx,
                matrix.b * xs[i] + matrix.d * ys[i] + matrix.ty);
        }
        return;
    }
    if (MovieClip* nested = get_clip_by_id(handle, id)) {
        collect_movieclip_bounds(handle, *nested, frame_index, matrix, bounds, depth + 1);
    }
}

void collect_movieclip_bounds(ScHandle* handle, MovieClip& clip, int32_t frame_index,
                              const Matrix2D& parent, SceneBounds& bounds, int depth) {
    if (depth > kMaxMovieClipNestingDepth || clip.frames.empty()) return;
    const int32_t frame = (frame_index % static_cast<int32_t>(clip.frames.size()) +
                            static_cast<int32_t>(clip.frames.size())) % static_cast<int32_t>(clip.frames.size());
    size_t offset = 0, count = 0;
    if (!frame_range(clip, frame, offset, count)) return;
    MatrixBank* bank = clip.bank_index < handle->swf.matrixBanks.size()
        ? &handle->swf.matrixBanks[clip.bank_index] : nullptr;
    for (size_t i = 0; i < count; ++i) {
        const MovieClipFrameElement& element = clip.frame_elements[offset + i];
        if (element.instance_index >= clip.childrens.size()) continue;
        const auto& instance = clip.childrens[element.instance_index];
        Matrix2D local = identity_matrix();
        if (bank && element.matrix_index != 0xFFFF && element.matrix_index < bank->matrices.size()) {
            local = bank->matrices[element.matrix_index];
        }
        const Matrix2D combined = multiply_matrix(parent, local);
        int32_t child_frame = 0;
        if (MovieClip* nested = get_clip_by_id(handle, instance.id)) {
            child_frame = static_cast<int32_t>(std::floor(
                frame * nested->frame_rate / static_cast<float>(std::max<int>(1, clip.frame_rate))));
        }
        collect_symbol_bounds(handle, instance.id, child_frame, combined, bounds, depth + 1);
    }
}

namespace {
using ClipBoundsCache = std::unordered_map<const MovieClip*, SceneBounds>;
using ClipBoundsStack = std::unordered_set<const MovieClip*>;

void include_transformed_bounds(SceneBounds& target, const SceneBounds& source,
                                const Matrix2D& matrix) {
    if (!source.valid) return;
    const float xs[4] = {source.min_x, source.max_x, source.max_x, source.min_x};
    const float ys[4] = {source.min_y, source.min_y, source.max_y, source.max_y};
    for (int i = 0; i < 4; ++i) {
        include_bounds_point(target,
            matrix.a * xs[i] + matrix.c * ys[i] + matrix.tx,
            matrix.b * xs[i] + matrix.d * ys[i] + matrix.ty);
    }
}

SceneBounds calculate_movieclip_local_bounds_all_frames(
    ScHandle* handle, MovieClip& clip, ClipBoundsCache& cache,
    ClipBoundsStack& stack, int depth) {
    const auto cached = cache.find(&clip);
    if (cached != cache.end()) return cached->second;
    SceneBounds bounds;
    if (!handle || depth > kMaxMovieClipNestingDepth || clip.frames.empty() || !stack.insert(&clip).second) {
        return bounds;
    }

    MatrixBank* bank = clip.bank_index < handle->swf.matrixBanks.size()
        ? &handle->swf.matrixBanks[clip.bank_index] : nullptr;
    for (size_t frame = 0; frame < clip.frames.size(); ++frame) {
        size_t offset = 0;
        size_t count = 0;
        if (!frame_range(clip, static_cast<int32_t>(frame), offset, count)) continue;
        for (size_t i = 0; i < count; ++i) {
            const MovieClipFrameElement& element = clip.frame_elements[offset + i];
            if (element.instance_index >= clip.childrens.size()) continue;
            const auto& instance = clip.childrens[element.instance_index];
            Matrix2D local = identity_matrix();
            if (bank && element.matrix_index != 0xFFFF &&
                element.matrix_index < bank->matrices.size()) {
                local = bank->matrices[element.matrix_index];
            }
            if (MovieClip* nested = get_clip_by_id(handle, instance.id)) {
                const SceneBounds nested_bounds = calculate_movieclip_local_bounds_all_frames(
                    handle, *nested, cache, stack, depth + 1);
                include_transformed_bounds(bounds, nested_bounds, local);
            } else {
                collect_symbol_bounds(handle, instance.id, 0, local, bounds, depth + 1);
            }
        }
    }

    stack.erase(&clip);
    cache.emplace(&clip, bounds);
    return bounds;
}
}

void collect_movieclip_bounds_all_frames(ScHandle* handle, MovieClip& clip,
                                         const Matrix2D& parent, SceneBounds& bounds,
                                         int depth) {
    ClipBoundsCache cache;
    ClipBoundsStack stack;
    const SceneBounds local = calculate_movieclip_local_bounds_all_frames(
        handle, clip, cache, stack, depth);
    include_transformed_bounds(bounds, local, parent);
}

namespace {

bool layer_element_and_symbol(ScHandle* handle, int32_t clip_index, int32_t frame_index,
                              int32_t layer_index, MovieClip*& clip,
                              MovieClipFrameElement*& element, uint16_t& symbol_id,
                              int32_t& nested_frame, bool include_hidden = false) {
    clip = get_clip(handle, clip_index);
    element = nullptr;
    if (!clip || layer_index < 0 || static_cast<size_t>(layer_index) >= clip->childrens.size()) {
        return false;
    }
    size_t offset = 0;
    size_t count = 0;
    if (!frame_range(*clip, frame_index, offset, count)) return false;
    for (size_t i = 0; i < count; ++i) {
        auto& candidate = clip->frame_elements[offset + i];
        if (candidate.instance_index == static_cast<uint16_t>(layer_index)) {
            element = &candidate;
            break;
        }
    }
    if (!element && include_hidden) {
        const auto hidden = handle->hidden_frame_elements.find(
            hidden_element_key(clip_index, frame_index, layer_index));
        if (hidden != handle->hidden_frame_elements.end()) {
            element = &hidden->second.element;
        }
    }
    if (!element) return false;
    symbol_id = clip->childrens[static_cast<size_t>(layer_index)].id;
    nested_frame = 0;
    if (MovieClip* nested = get_clip_by_id(handle, symbol_id)) {
        nested_frame = static_cast<int32_t>(std::floor(
            frame_index * nested->frame_rate /
            static_cast<float>(std::max<int>(1, clip->frame_rate))));
    }
    return true;
}

SceneBounds stage_bounds_for_frame(ScHandle* handle, int32_t clip_index,
                                   MovieClip& clip, int32_t frame_index) {
    auto found = handle->stage_bounds.find(clip_index);
    if (found != handle->stage_bounds.end() && found->second.valid) {
        return found->second;
    }
    SceneBounds bounds = calculate_stage_bounds(handle, clip, frame_index);
    if (bounds.valid) {
        handle->stage_bounds[clip_index] = bounds;
    }
    return bounds;
}

void collect_layer_bounds(ScHandle* handle, uint16_t symbol_id, int32_t nested_frame,
                          const Matrix2D& matrix, SceneBounds& bounds) {
    if (MovieClip* nested = get_clip_by_id(handle, symbol_id)) {
        collect_movieclip_bounds_all_frames(handle, *nested, matrix, bounds, 0);
        return;
    }
    collect_symbol_bounds(handle, symbol_id, nested_frame, matrix, bounds, 0);
}

void attach_owned_matrix(ScHandle* handle, MovieClip& clip,
                         MovieClipFrameElement& element, const Matrix2D& matrix) {
    if (clip.bank_index >= handle->swf.matrixBanks.size()) {
        handle->swf.matrixBanks.resize(static_cast<size_t>(clip.bank_index) + 1);
    }
    auto& bank = handle->swf.matrixBanks[clip.bank_index];
    if (bank.matrices.size() >= 0xFFFF) return;
    bank.matrices.emplace_back(matrix);
    element.matrix_index = static_cast<uint16_t>(bank.matrices.size() - 1);
    handle->owned_matrix_keys.insert(owned_matrix_key(clip.bank_index, element.matrix_index));
}

}

void center_layer_on_stage(ScHandle* handle, int32_t clip_index,
                           int32_t frame_index, int32_t layer_index) {
    if (!handle) return;
    MovieClip* clip = nullptr;
    MovieClipFrameElement* element = nullptr;
    uint16_t symbol_id = 0;
    int32_t nested_frame = 0;
    if (!layer_element_and_symbol(handle, clip_index, frame_index, layer_index,
                                  clip, element, symbol_id, nested_frame)) {
        return;
    }

    const SceneBounds stage = stage_bounds_for_frame(handle, clip_index, *clip, frame_index);
    if (!stage.valid) return;
    const float stage_width = stage.max_x - stage.min_x;
    const float stage_height = stage.max_y - stage.min_y;
    if (!(stage_width > 0.f) || !(stage_height > 0.f)) return;

    SceneBounds object;
    Matrix2D matrix = identity_matrix();
    collect_layer_bounds(handle, symbol_id, nested_frame, matrix, object);
    if (!object.valid || object.max_x <= object.min_x || object.max_y <= object.min_y) return;

    const float object_width = object.max_x - object.min_x;
    const float object_height = object.max_y - object.min_y;
    const float fit_scale = std::min({
        1.f,
        stage_width * 0.98f / object_width,
        stage_height * 0.98f / object_height,
    });
    if (!std::isfinite(fit_scale) || fit_scale <= 0.f) return;
    matrix.a = fit_scale;
    matrix.d = fit_scale;
    object = SceneBounds{};
    collect_layer_bounds(handle, symbol_id, nested_frame, matrix, object);
    if (!object.valid) return;

    matrix.tx = (stage.min_x + stage.max_x - object.min_x - object.max_x) * 0.5f;
    matrix.ty = (stage.min_y + stage.max_y - object.min_y - object.max_y) * 0.5f;
    attach_owned_matrix(handle, *clip, *element, matrix);
}

void constrain_layer_matrix_to_stage(ScHandle* handle, int32_t clip_index,
                                     int32_t frame_index, int32_t layer_index,
                                     Matrix2D& matrix) {
    if (!handle) return;
    MovieClip* clip = nullptr;
    MovieClipFrameElement* element = nullptr;
    uint16_t symbol_id = 0;
    int32_t nested_frame = 0;
    if (!layer_element_and_symbol(handle, clip_index, frame_index, layer_index,
                                  clip, element, symbol_id, nested_frame, true)) {
        return;
    }

    const SceneBounds stage = stage_bounds_for_frame(handle, clip_index, *clip, frame_index);
    if (!stage.valid) return;
    const float stage_width = stage.max_x - stage.min_x;
    const float stage_height = stage.max_y - stage.min_y;
    if (!(stage_width > 0.f) || !(stage_height > 0.f)) return;

    SceneBounds object;
    collect_layer_bounds(handle, symbol_id, nested_frame, matrix, object);
    if (!object.valid || object.max_x <= object.min_x || object.max_y <= object.min_y) return;

    const float object_width = object.max_x - object.min_x;
    const float object_height = object.max_y - object.min_y;
    const float fit_scale = std::min({
        1.f,
        stage_width * 0.98f / object_width,
        stage_height * 0.98f / object_height,
    });
    if (std::isfinite(fit_scale) && fit_scale > 0.f && fit_scale < 0.999999f) {
        matrix.a *= fit_scale;
        matrix.b *= fit_scale;
        matrix.c *= fit_scale;
        matrix.d *= fit_scale;
        object = SceneBounds{};
        collect_layer_bounds(handle, symbol_id, nested_frame, matrix, object);
        if (!object.valid) return;
    }

    const float current_width = object.max_x - object.min_x;
    const float current_height = object.max_y - object.min_y;
    float dx = 0.f;
    float dy = 0.f;
    if (current_width >= stage_width) {
        dx = (stage.min_x + stage.max_x - object.min_x - object.max_x) * 0.5f;
    } else if (object.min_x < stage.min_x) {
        dx = stage.min_x - object.min_x;
    } else if (object.max_x > stage.max_x) {
        dx = stage.max_x - object.max_x;
    }
    if (current_height >= stage_height) {
        dy = (stage.min_y + stage.max_y - object.min_y - object.max_y) * 0.5f;
    } else if (object.min_y < stage.min_y) {
        dy = stage.min_y - object.min_y;
    } else if (object.max_y > stage.max_y) {
        dy = stage.max_y - object.max_y;
    }
    matrix.tx += dx;
    matrix.ty += dy;
}

}

int32_t sc_stage_get_bounds(ScHandle* handle, int32_t clip_index, float* output) {
    if (!handle || !output) return 0;
    auto* clip = scffi::get_clip(handle, clip_index);
    if (!clip) return 0;

    auto found = handle->stage_bounds.find(clip_index);
    SceneBounds bounds;
    if (found != handle->stage_bounds.end() && found->second.valid) {
        bounds = found->second;
    } else {
        bounds = scffi::render::calculate_stage_bounds(handle, *clip);
        if (bounds.valid) handle->stage_bounds[clip_index] = bounds;
    }
    if (!bounds.valid || !std::isfinite(bounds.min_x) || !std::isfinite(bounds.min_y) ||
        !std::isfinite(bounds.max_x) || !std::isfinite(bounds.max_y) ||
        bounds.max_x <= bounds.min_x || bounds.max_y <= bounds.min_y) {
        return 0;
    }
    output[0] = bounds.min_x;
    output[1] = bounds.min_y;
    output[2] = bounds.max_x;
    output[3] = bounds.max_y;
    return 1;
}

int32_t sc_stage_set_viewport_aspect(ScHandle* handle, float aspect) {
    if (!handle || !std::isfinite(aspect) || aspect < 0.01f || aspect > 100.f) return 0;
    if (std::fabs(handle->stage_viewport_aspect - aspect) < 0.0001f) return 1;
    handle->stage_viewport_aspect = aspect;

    handle->stage_bounds.clear();
    return 1;
}

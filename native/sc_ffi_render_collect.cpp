#include "sc_ffi_render_internal.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstring>
#include <limits>
#include <memory>
#include <mutex>
#include <utility>

using namespace sc::flash;
using namespace scffi;
using namespace scffi::render;

namespace scffi::render {
Matrix2D multiply_matrix(const Matrix2D& p, const Matrix2D& c) {
    Matrix2D r;
    r.a = p.a * c.a + p.c * c.b;
    r.b = p.b * c.a + p.d * c.b;
    r.c = p.a * c.c + p.c * c.d;
    r.d = p.b * c.c + p.d * c.d;
    r.tx = p.a * c.tx + p.c * c.ty + p.tx;
    r.ty = p.b * c.tx + p.d * c.ty + p.ty;
    return r;
}

RenderVertex transform_vertex(const ShapeDrawBitmapCommandVertex& v, const Matrix2D& m) {
    return {m.a * v.x + m.c * v.y + m.tx, m.b * v.x + m.d * v.y + m.ty, v.u, v.v};
}

void include_bounds(Renderer& r, const RenderVertex& p) {
    if (!std::isfinite(p.x) || !std::isfinite(p.y)) return;
    r.min_x = std::min(r.min_x, p.x); r.min_y = std::min(r.min_y, p.y);
    r.max_x = std::max(r.max_x, p.x); r.max_y = std::max(r.max_y, p.y);
}

bool add_triangle(Renderer& r, const ShapeDrawBitmapCommand& command, const std::array<size_t, 3>& indices,
                  const Matrix2D& matrix, const ColorTransform* color, int32_t active_mask, int32_t target_mask) {
    auto texture_image = ensure_texture_cache(r.handle, command.texture_index);
    if (!texture_image) return false;
    if (indices[0] >= command.vertices.size() || indices[1] >= command.vertices.size() || indices[2] >= command.vertices.size()) return false;
    RenderTriangle triangle;
    triangle.image = std::move(texture_image);
    for (size_t i = 0; i < 3; i++) {
        triangle.p[i] = transform_vertex(command.vertices[indices[i]], matrix);
        if (!std::isfinite(triangle.p[i].x) || !std::isfinite(triangle.p[i].y)) return false;
        include_bounds(r, triangle.p[i]);
    }
    if (color) {
        triangle.mr = color->multiply.r / 255.f;
        triangle.mg = color->multiply.g / 255.f;
        triangle.mb = color->multiply.b / 255.f;
        triangle.ar = color->add.r;
        triangle.ag = color->add.g;
        triangle.ab = color->add.b;
        triangle.alpha = color->alpha / 255.f;
    }
    if (target_mask >= 0 && static_cast<size_t>(target_mask) < r.masks.size()) {
        triangle.mask_index = active_mask;
        r.masks[static_cast<size_t>(target_mask)].triangles.push_back(std::move(triangle));
    } else {
        triangle.mask_index = active_mask;
        r.triangles.push_back(std::move(triangle));
    }
    return true;
}

void collect_clip(Renderer& r, MovieClip& clip, int32_t frame_index, const Matrix2D& parent,
                  const ColorTransform* inherited_color, int depth, int32_t inherited_mask,
                  int32_t target_mask, int32_t root_layer_filter_mode,
                  int32_t root_layer_filter_index) {
    if (depth > kMaxMovieClipNestingDepth) { r.diagnostics[1]++; return; }
    if (clip.frames.empty()) { r.diagnostics[1]++; return; }
    const int32_t frame = (frame_index % static_cast<int32_t>(clip.frames.size()) + static_cast<int32_t>(clip.frames.size())) % static_cast<int32_t>(clip.frames.size());
    size_t offset = 0, count = 0;
    if (!frame_range(clip, frame, offset, count)) { r.diagnostics[4]++; return; }
    MatrixBank* bank = clip.bank_index < r.handle->swf.matrixBanks.size() ? &r.handle->swf.matrixBanks[clip.bank_index] : nullptr;

    int32_t active_mask = target_mask >= 0 ? -1 : inherited_mask;
    int32_t previous_mask = -1;
    bool capture_next_as_mask = false;

    for (size_t i = 0; i < count; i++) {
        const MovieClipFrameElement& element = clip.frame_elements[offset + i];
        if (element.instance_index >= clip.childrens.size()) { r.diagnostics[4]++; continue; }
        const auto& instance = clip.childrens[element.instance_index];
        MovieClipModifier* modifier = get_modifier_by_id(r.handle, instance.id);

        if (depth == 0 && root_layer_filter_mode == 2 && modifier != nullptr) {
            continue;
        }
        if (depth == 0 && modifier == nullptr && root_layer_filter_mode != 0 &&
            root_layer_filter_index >= 0) {
            const bool is_target = element.instance_index ==
                static_cast<uint16_t>(root_layer_filter_index);
            if (root_layer_filter_mode == 1 && is_target) {

                if (capture_next_as_mask) {
                    capture_next_as_mask = false;
                    previous_mask = -1;
                    active_mask = inherited_mask;
                }
                continue;
            }
            if (root_layer_filter_mode == 2 && !is_target) {
                continue;
            }
        }

        if (modifier) {
            if (target_mask >= 0) {

                continue;
            }
            switch (modifier->type) {
                case MovieClipModifier::Type::Mask:
                    capture_next_as_mask = true;
                    break;
                case MovieClipModifier::Type::Masked:
                    active_mask = previous_mask >= 0 ? previous_mask : inherited_mask;
                    break;
                case MovieClipModifier::Type::Unmasked:
                    active_mask = inherited_mask;
                    break;
                default:
                    break;
            }
            continue;
        }

        int32_t child_target_mask = target_mask;
        int32_t child_active_mask = active_mask;
        if (capture_next_as_mask && target_mask < 0) {
            RenderMask mask;
            mask.parent_mask = inherited_mask;
            r.masks.emplace_back(std::move(mask));
            child_target_mask = static_cast<int32_t>(r.masks.size() - 1);
            child_active_mask = -1;
            previous_mask = child_target_mask;
        }
        capture_next_as_mask = false;

        if (instance.blend_mode != DisplayObjectInstance::BlendMode::Normal &&
            instance.blend_mode != DisplayObjectInstance::BlendMode::Layer) {
            r.diagnostics[5]++;
        }
        Matrix2D local = identity_matrix();
        if (element.matrix_index != 0xFFFF) {
            if (bank && element.matrix_index < bank->matrices.size()) local = bank->matrices[element.matrix_index];
            else r.diagnostics[4]++;
        }
        if (element.colorTransform_index != 0xFFFF && (!bank || element.colorTransform_index >= bank->color_transforms.size())) {
            r.diagnostics[4]++;
        }
        const Matrix2D combined = multiply_matrix(parent, local);
        const ColorTransform* local_color = nullptr;
        if (bank && element.colorTransform_index != 0xFFFF && element.colorTransform_index < bank->color_transforms.size()) {
            local_color = &bank->color_transforms[element.colorTransform_index];
        }
        ColorTransform combined_color;
        const ColorTransform* color = inherited_color;
        if (inherited_color && local_color) {
            combined_color = (*inherited_color) * (*local_color);
            color = &combined_color;
        } else if (local_color) {
            color = local_color;
        }

        if (Shape* shape = get_shape_by_id(r.handle, instance.id)) {
            if (shape->commands.empty()) {
                r.diagnostics[3]++;
                continue;
            }
            bool rendered_shape = false;
            for (const ShapeDrawBitmapCommand& command : shape->commands) {
                const size_t n = command.vertices.size();
                auto texture_image = ensure_texture_cache(r.handle, command.texture_index);
                if (!texture_image || texture_image->depth() != wk::Image::PixelDepth::RGBA8) {
                    r.diagnostics[2]++;
                    continue;
                }
                if (n < 3) {
                    r.diagnostics[4]++;
                    continue;
                }
                if (command.type == TriangulatorFunction::Fan) {
                    for (size_t v = 1; v + 1 < n; v++) {
                        rendered_shape |= add_triangle(r, command, {0, v, v + 1}, combined, color,
                            child_target_mask >= 0 ? inherited_mask : child_active_mask, child_target_mask);
                    }
                } else {
                    for (size_t v = 0; v + 2 < n; v++) {
                        if ((v & 1) == 0) rendered_shape |= add_triangle(r, command, {v, v + 1, v + 2}, combined, color,
                            child_target_mask >= 0 ? inherited_mask : child_active_mask, child_target_mask);
                        else rendered_shape |= add_triangle(r, command, {v + 1, v, v + 2}, combined, color,
                            child_target_mask >= 0 ? inherited_mask : child_active_mask, child_target_mask);
                    }
                }
            }
            if (!rendered_shape && shape->commands.size() > 0 && r.diagnostics[2] == 0 && r.diagnostics[4] == 0) {
                r.diagnostics[4]++;
            }
        } else if (MovieClip* nested = get_clip_by_id(r.handle, instance.id)) {
            if (nested->frames.empty()) {
                r.diagnostics[1]++;
                continue;
            }
            const int parent_rate = std::max<int>(1, clip.frame_rate);
            const int nested_frame = static_cast<int>(std::floor(frame * nested->frame_rate / static_cast<float>(parent_rate)));
            collect_clip(r, *nested, nested_frame, combined, color, depth + 1,
                child_target_mask >= 0 ? inherited_mask : child_active_mask, child_target_mask, 0, -1);
        } else if (get_text_field_by_id(r.handle, instance.id)) {

        } else {

            r.diagnostics[1]++;
        }
    }
}

void collect_movieclip_bounds(ScHandle* handle, MovieClip& clip, int32_t frame_index,
                              const Matrix2D& parent, SceneBounds& bounds, int depth);

SceneBounds calculate_stage_bounds(ScHandle* handle, MovieClip& clip, int32_t preferred_frame) {
    SceneBounds bounds;

    (void)preferred_frame;
    collect_movieclip_bounds_all_frames(handle, clip, identity_matrix(), bounds, 0);
    if (!bounds.valid) {

        float aspect = handle ? handle->stage_viewport_aspect : 1.f;
        if (!std::isfinite(aspect) || aspect < 0.01f) aspect = 1.f;
        constexpr float default_stage_height = 512.f;
        const float default_stage_width = default_stage_height * aspect;
        bounds.min_x = -default_stage_width * 0.5f;
        bounds.max_x = default_stage_width * 0.5f;
        bounds.min_y = -default_stage_height * 0.5f;
        bounds.max_y = default_stage_height * 0.5f;
        bounds.valid = true;
        return bounds;
    }
    if (bounds.valid) {
        const float span_x = std::max(1.f, bounds.max_x - bounds.min_x);
        const float span_y = std::max(1.f, bounds.max_y - bounds.min_y);
        const float margin_x = std::max(96.f, span_x);
        const float margin_y = std::max(96.f, span_y);
        bounds.min_x -= margin_x;
        bounds.min_y -= margin_y;
        bounds.max_x += margin_x;
        bounds.max_y += margin_y;

        const float viewport_aspect = handle ? handle->stage_viewport_aspect : 0.f;
        if (std::isfinite(viewport_aspect) && viewport_aspect > 0.01f) {
            const float width = bounds.max_x - bounds.min_x;
            const float height = bounds.max_y - bounds.min_y;
            const float current_aspect = width / std::max(1.f, height);
            const float center_x = (bounds.min_x + bounds.max_x) * 0.5f;
            const float center_y = (bounds.min_y + bounds.max_y) * 0.5f;
            if (current_aspect > viewport_aspect) {
                const float expanded_height = width / viewport_aspect;
                bounds.min_y = center_y - expanded_height * 0.5f;
                bounds.max_y = center_y + expanded_height * 0.5f;
            } else if (current_aspect < viewport_aspect) {
                const float expanded_width = height * viewport_aspect;
                bounds.min_x = center_x - expanded_width * 0.5f;
                bounds.max_x = center_x + expanded_width * 0.5f;
            }
        }
    }
    return bounds;
}

}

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

int32_t sc_pick_layer(ScHandle* h, int32_t ci, int32_t fi, float scene_x, float scene_y) {
    auto* clip = get_clip(h, ci);
    if (!clip || !std::isfinite(scene_x) || !std::isfinite(scene_y)) return -1;
    size_t offset = 0, count = 0;
    if (!frame_range(*clip, fi, offset, count)) return -1;
    MatrixBank* bank = clip->bank_index < h->swf.matrixBanks.size() ? &h->swf.matrixBanks[clip->bank_index] : nullptr;
    for (size_t reverse = count; reverse > 0; --reverse) {
        const MovieClipFrameElement& element = clip->frame_elements[offset + reverse - 1];
        if (element.instance_index >= clip->childrens.size()) continue;
        const auto& instance = clip->childrens[element.instance_index];
        Matrix2D local = identity_matrix();
        if (bank && element.matrix_index != 0xFFFF && element.matrix_index < bank->matrices.size()) local = bank->matrices[element.matrix_index];
        if (Shape* shape = get_shape_by_id(h, instance.id)) {
            if (shape_hit_test(h, *shape, local, scene_x, scene_y)) return element.instance_index;
        } else if (TextField* field = get_text_field_by_id(h, instance.id)) {
            if (text_field_hit_test(*field, local, scene_x, scene_y)) return element.instance_index;
        } else if (MovieClip* nested = get_clip_by_id(h, instance.id)) {
            const int nested_frame = static_cast<int>(std::floor(fi * nested->frame_rate / static_cast<float>(std::max<int>(1, clip->frame_rate))));
            if (clip_hit_test(h, *nested, nested_frame, local, scene_x, scene_y, 1)) return element.instance_index;
        }
    }
    return -1;
}

int32_t sc_layer_bounds(ScHandle* h, int32_t ci, int32_t fi, int32_t li, float* output) {
    auto* clip = get_clip(h, ci);
    if (!h || !clip || !output || li < 0 || static_cast<size_t>(li) >= clip->childrens.size()) return 0;
    size_t offset = 0, count = 0;
    if (!frame_range(*clip, fi, offset, count)) return 0;
    const MovieClipFrameElement* selected = nullptr;
    for (size_t i = 0; i < count; ++i) {
        const auto& element = clip->frame_elements[offset + i];
        if (element.instance_index == static_cast<uint16_t>(li)) { selected = &element; break; }
    }
    if (!selected) return 0;
    Matrix2D local = identity_matrix();
    if (clip->bank_index < h->swf.matrixBanks.size()) {
        const auto& bank = h->swf.matrixBanks[clip->bank_index];
        if (selected->matrix_index != 0xFFFF && selected->matrix_index < bank.matrices.size()) {
            local = bank.matrices[selected->matrix_index];
        }
    }
    SceneBounds bounds;
    const uint16_t symbol_id = clip->childrens[static_cast<size_t>(li)].id;
    if (MovieClip* nested = get_clip_by_id(h, symbol_id)) {

        collect_movieclip_bounds_all_frames(h, *nested, local, bounds, 0);
    } else {
        collect_symbol_bounds(h, symbol_id, 0, local, bounds, 0);
    }
    if (!bounds.valid || bounds.min_x >= bounds.max_x || bounds.min_y >= bounds.max_y) return 0;
    output[0] = bounds.min_x;
    output[1] = bounds.min_y;
    output[2] = bounds.max_x;
    output[3] = bounds.max_y;
    return 1;
}

int32_t sc_layer_frame_bounds(ScHandle* h, int32_t ci, int32_t fi, int32_t li, float* output) {
    auto* clip = get_clip(h, ci);
    if (!h || !clip || !output || li < 0 || static_cast<size_t>(li) >= clip->childrens.size()) return 0;
    size_t offset = 0, count = 0;
    if (!frame_range(*clip, fi, offset, count)) return 0;
    const MovieClipFrameElement* selected = nullptr;
    for (size_t i = 0; i < count; ++i) {
        const auto& element = clip->frame_elements[offset + i];
        if (element.instance_index == static_cast<uint16_t>(li)) {
            selected = &element;
            break;
        }
    }
    if (!selected) return 0;

    Matrix2D local = identity_matrix();
    if (clip->bank_index < h->swf.matrixBanks.size()) {
        const auto& bank = h->swf.matrixBanks[clip->bank_index];
        if (selected->matrix_index != 0xFFFF && selected->matrix_index < bank.matrices.size()) {
            local = bank.matrices[selected->matrix_index];
        }
    }

    const uint16_t symbol_id = clip->childrens[static_cast<size_t>(li)].id;
    int32_t nested_frame = 0;
    if (MovieClip* nested = get_clip_by_id(h, symbol_id)) {
        nested_frame = static_cast<int32_t>(std::floor(
            fi * nested->frame_rate /
            static_cast<float>(std::max<int>(1, clip->frame_rate))));
    }

    SceneBounds bounds;
    collect_symbol_bounds(h, symbol_id, nested_frame, local, bounds, 0);
    if (!bounds.valid || bounds.min_x >= bounds.max_x || bounds.min_y >= bounds.max_y) return 0;
    output[0] = bounds.min_x;
    output[1] = bounds.min_y;
    output[2] = bounds.max_x;
    output[3] = bounds.max_y;
    return 1;
}

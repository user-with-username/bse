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

int32_t sc_frame_label(ScHandle* h, int32_t ci, int32_t fi, char* output, int32_t capacity) {
    auto* clip = get_clip(h, ci);
    if (!clip || fi < 0 || static_cast<size_t>(fi) >= clip->frames.size() || !output || capacity <= 0) return -1;
    const auto& label = clip->frames[static_cast<size_t>(fi)].label;
    const size_t count = std::min(static_cast<size_t>(capacity - 1), static_cast<size_t>(label.length()));
    if (count) std::memcpy(output, label.data(), count);
    output[count] = '\0';
    return static_cast<int32_t>(count);
}

int32_t sc_frame_set_label(ScHandle* h, int32_t ci, int32_t fi, const char* label) {
    auto* clip = get_clip(h, ci);
    if (!clip || fi < 0 || static_cast<size_t>(fi) >= clip->frames.size() || !label) return 0;
    clip->frames[static_cast<size_t>(fi)].label = make_limited_swf_string(label);
    return 1;
}

int32_t sc_clip_set_fps(ScHandle* h, int32_t ci, int32_t fps) {
    auto* clip = get_clip(h, ci);
    if (!clip || fps < 1 || fps > 120) return 0;
    clip->frame_rate = static_cast<uint8_t>(fps);
    h->stage_bounds.clear();
    clear_cached_render_scenes(h);
    return 1;
}

int32_t sc_frame_add(ScHandle* h, int32_t ci) {
    auto* clip = get_clip(h, ci);
    if (!clip || clip->frames.size() >= 65535) return -1;
    try {
        MovieClipFrame frame;
        frame.elements_count = 0;
        frame.label = SWFString("");
        clip->frames.emplace_back(std::move(frame));
        invalidate_frame_range_cache();
        h->owned_matrix_keys.clear();
        h->stage_bounds.clear();
        clear_cached_render_scenes(h);
        return static_cast<int32_t>(clip->frames.size() - 1);
    } catch (...) {
        g_last_error = "Could not add a frame";
        return -1;
    }
}

int32_t sc_frame_duplicate(ScHandle* h, int32_t ci, int32_t fi) {
    auto* clip = get_clip(h, ci);
    if (!clip || fi < 0 || static_cast<size_t>(fi) >= clip->frames.size() || clip->frames.size() >= 65535) return -1;
    try {
        size_t offset = 0;
        size_t count = 0;
        if (!frame_range(*clip, fi, offset, count) || count > 0xFFFF) return -1;

        MovieClipFrame frame = clip->frames[static_cast<size_t>(fi)];
        frame.label = SWFString("");
        MovieClipFrameArray updated_frames = clip->frames;
        MovieClipFrameElementsArray updated_elements = clip->frame_elements;
        updated_frames.insert(updated_frames.begin() + fi + 1, std::move(frame));
        std::vector<MovieClipFrameElement> copied;
        copied.reserve(count);
        for (size_t i = 0; i < count; ++i) copied.push_back(clip->frame_elements[offset + i]);
        updated_elements.insert(
            updated_elements.begin() + static_cast<std::ptrdiff_t>(offset + count),
            copied.begin(), copied.end());
        clip->frames = std::move(updated_frames);
        clip->frame_elements = std::move(updated_elements);

        invalidate_frame_range_cache();
        shift_hidden_frames(h, ci, fi, true);
        h->owned_matrix_keys.clear();
        h->stage_bounds.clear();
        clear_cached_render_scenes(h);
        return fi + 1;
    } catch (...) {
        g_last_error = "Could not duplicate the frame";
        return -1;
    }
}

int32_t sc_frame_delete(ScHandle* h, int32_t ci, int32_t fi) {
    auto* clip = get_clip(h, ci);
    if (!clip || fi < 0 || static_cast<size_t>(fi) >= clip->frames.size() || clip->frames.size() <= 1) return 0;
    try {
        size_t offset = 0;
        size_t count = 0;
        if (!frame_range(*clip, fi, offset, count)) return 0;

        clip->frames.erase(clip->frames.begin() + fi);
        clip->frame_elements.erase(
            clip->frame_elements.begin() + static_cast<std::ptrdiff_t>(offset),
            clip->frame_elements.begin() + static_cast<std::ptrdiff_t>(offset + count));

        invalidate_frame_range_cache();
        shift_hidden_frames(h, ci, fi, false);
        h->owned_matrix_keys.clear();
        h->stage_bounds.clear();
        clear_cached_render_scenes(h);
        return 1;
    } catch (...) {
        g_last_error = "Could not delete the frame";
        return 0;
    }
}

int32_t sc_layer_get_matrix(ScHandle* h, int32_t ci, int32_t fi, int32_t li, float* values) {
    auto* c = get_clip(h, ci);
    if (!c || !values || fi < 0 || static_cast<size_t>(fi) >= c->frames.size() ||
        li < 0 || static_cast<size_t>(li) >= c->childrens.size()) return 0;
    auto* e = frame_layer_element(*c, fi, li);
    if (!e) {
        const auto hidden = h->hidden_frame_elements.find(hidden_element_key(ci, fi, li));
        if (hidden == h->hidden_frame_elements.end()) return 0;
        e = &hidden->second.element;
    }
    Matrix2D m = layer_matrix(h, *c, *e);
    values[0] = m.a; values[1] = m.b; values[2] = m.c; values[3] = m.d; values[4] = m.tx; values[5] = m.ty;
    return 1;
}
int32_t sc_layer_set_matrix(ScHandle* h, int32_t ci, int32_t fi, int32_t li, const float* values) {
    auto* c = get_clip(h, ci);
    if (!c || !values || fi < 0 || static_cast<size_t>(fi) >= c->frames.size() ||
        li < 0 || static_cast<size_t>(li) >= c->childrens.size()) return 0;
    auto* element = frame_layer_element(*c, fi, li);
    if (!element) {
        const auto hidden = h->hidden_frame_elements.find(hidden_element_key(ci, fi, li));
        if (hidden == h->hidden_frame_elements.end()) return 0;
        element = &hidden->second.element;
    }
    for (int i = 0; i < 6; ++i) {
        if (!std::isfinite(values[i]) || std::fabs(values[i]) > 100000.f) return 0;
    }
    if (c->bank_index >= h->swf.matrixBanks.size()) {
        h->swf.matrixBanks.resize(static_cast<size_t>(c->bank_index) + 1);
    }
    auto& bank = h->swf.matrixBanks[c->bank_index];
    Matrix2D edited = element->matrix_index == 0xFFFF ? identity_matrix() : layer_matrix(h, *c, *element);
    edited.a = values[0]; edited.b = values[1]; edited.c = values[2]; edited.d = values[3];
    edited.tx = values[4]; edited.ty = values[5];

    scffi::render::constrain_layer_matrix_to_stage(h, ci, fi, li, edited);

    if (element->matrix_index != 0xFFFF && element->matrix_index < bank.matrices.size() &&
        h->owned_matrix_keys.find(owned_matrix_key(c->bank_index, element->matrix_index)) != h->owned_matrix_keys.end()) {
        bank.matrices[element->matrix_index] = edited;
        clear_cached_render_scenes(h);
        return 1;
    }
    if (bank.matrices.size() >= 0xFFFF) return 0;
    bank.matrices.emplace_back(edited);
    element->matrix_index = static_cast<uint16_t>(bank.matrices.size() - 1);
    h->owned_matrix_keys.insert(owned_matrix_key(c->bank_index, element->matrix_index));
    clear_cached_render_scenes(h);
    return 1;
}
int32_t sc_layer_get_alpha(ScHandle* h, int32_t ci, int32_t fi, int32_t li, float* alpha_percent) {
    auto* c = get_clip(h, ci);
    if (!c || !alpha_percent || fi < 0 || static_cast<size_t>(fi) >= c->frames.size() ||
        li < 0 || static_cast<size_t>(li) >= c->childrens.size()) return 0;
    auto* element = frame_layer_element(*c, fi, li);
    if (!element) {
        const auto hidden = h->hidden_frame_elements.find(hidden_element_key(ci, fi, li));
        if (hidden == h->hidden_frame_elements.end()) return 0;
        element = &hidden->second.element;
    }
    if (element->colorTransform_index == 0xFFFF || c->bank_index >= h->swf.matrixBanks.size()) {
        *alpha_percent = 100.f;
        return 1;
    }
    const auto& colors = h->swf.matrixBanks[c->bank_index].color_transforms;
    if (element->colorTransform_index >= colors.size()) return 0;
    *alpha_percent = colors[element->colorTransform_index].alpha * (100.f / 255.f);
    return 1;
}
int32_t sc_layer_set_alpha(ScHandle* h, int32_t ci, int32_t fi, int32_t li, float alpha_percent) {
    auto* c = get_clip(h, ci);
    if (!c || !std::isfinite(alpha_percent) || alpha_percent < 0.f || alpha_percent > 100.f ||
        fi < 0 || static_cast<size_t>(fi) >= c->frames.size() ||
        li < 0 || static_cast<size_t>(li) >= c->childrens.size()) return 0;
    auto* element = frame_layer_element(*c, fi, li);
    if (!element) {
        const auto hidden = h->hidden_frame_elements.find(hidden_element_key(ci, fi, li));
        if (hidden == h->hidden_frame_elements.end()) return 0;
        element = &hidden->second.element;
    }
    if (c->bank_index >= h->swf.matrixBanks.size()) h->swf.matrixBanks.resize(static_cast<size_t>(c->bank_index) + 1);
    auto& bank = h->swf.matrixBanks[c->bank_index];
    size_t references = 0;
    if (element->colorTransform_index != 0xFFFF) {
        if (element->colorTransform_index >= bank.color_transforms.size()) return 0;
        for (const MovieClip& candidate : h->swf.movieclips) {
            if (candidate.bank_index != c->bank_index) continue;
            references += static_cast<size_t>(std::count_if(candidate.frame_elements.begin(), candidate.frame_elements.end(),
                [index = element->colorTransform_index](const MovieClipFrameElement& item) { return item.colorTransform_index == index; }));
        }
        for (const auto& hidden : h->hidden_frame_elements) {
            const int32_t hidden_clip_index = static_cast<int32_t>(hidden.first >> 32);
            if (hidden_clip_index < 0 || static_cast<size_t>(hidden_clip_index) >= h->swf.movieclips.size()) continue;
            const MovieClip& hidden_clip = h->swf.movieclips[static_cast<size_t>(hidden_clip_index)];
            if (hidden_clip.bank_index == c->bank_index && hidden.second.element.colorTransform_index == element->colorTransform_index) references++;
        }
    }
    ColorTransform edited;
    if (element->colorTransform_index != 0xFFFF) edited = bank.color_transforms[element->colorTransform_index];
    edited.alpha = static_cast<uint8_t>(std::clamp(std::lround(alpha_percent * 255.f / 100.f), 0l, 255l));
    if (element->colorTransform_index != 0xFFFF && references <= 1) {
        bank.color_transforms[element->colorTransform_index] = edited;
    } else {
        if (bank.color_transforms.size() >= 0xFFFF) return 0;
        bank.color_transforms.emplace_back(edited);
        element->colorTransform_index = static_cast<uint16_t>(bank.color_transforms.size() - 1);
    }
    clear_cached_render_scenes(h);
    return 1;
}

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

int32_t sc_layer_set_name(ScHandle* h, int32_t ci, int32_t li, const char* name) {
    auto* c = get_clip(h, ci); if (!c || li < 0 || static_cast<size_t>(li) >= c->childrens.size() || !name) return 0;
    c->childrens[li].name = make_limited_swf_string(name);
    return 1;
}
int32_t sc_layer_add(ScHandle* h, int32_t ci, int32_t fi, int32_t symbol_id, const char* layer_name) {
    auto* c = get_clip(h, ci);
    if (!c || symbol_id < 0 || symbol_id > 0xFFFF || c->childrens.size() >= 0xFFFF) return -1;
    const uint16_t object_id = static_cast<uint16_t>(symbol_id);
    const bool exists = get_shape_by_id(h, object_id) || get_clip_by_id(h, object_id) ||
        get_text_field_by_id(h, object_id) || get_modifier_by_id(h, object_id);
    if (!exists) return -1;
    size_t offset = 0, count = 0;
    if (!frame_range(*c, fi, offset, count) || count >= 0xFFFF) return -1;

    c->childrens.reserve(c->childrens.size() + 1);
    c->frame_elements.reserve(c->frame_elements.size() + 1);
    DisplayObjectInstance instance{};
    instance.id = object_id;
    const std::string fallback = "Layer_" + std::to_string(c->childrens.size() + 1);
    const char* requested_name = layer_name && *layer_name ? layer_name : fallback.c_str();
    instance.name = make_limited_swf_string(requested_name);
    c->childrens.emplace_back(instance);
    MovieClipFrameElement element{};
    element.instance_index = static_cast<uint16_t>(c->childrens.size() - 1);
    element.matrix_index = 0xFFFF;
    element.colorTransform_index = 0xFFFF;
    c->frame_elements.insert(c->frame_elements.begin() + static_cast<std::ptrdiff_t>(offset + count), element);
    c->frames[fi].elements_count++;
    invalidate_frame_range_cache();
    h->owned_matrix_keys.clear();
    const int32_t added_layer = static_cast<int32_t>(c->childrens.size() - 1);

    scffi::render::center_layer_on_stage(h, ci, fi, added_layer);
    clear_cached_render_scenes(h);
    return added_layer;
}
int32_t sc_layer_replace_symbol(ScHandle* h, int32_t ci, int32_t li, int32_t symbol_id) {
    auto* c = get_clip(h, ci);
    if (!c || li < 0 || static_cast<size_t>(li) >= c->childrens.size() || symbol_id < 0 || symbol_id > 0xFFFF) return 0;
    const uint16_t object_id = static_cast<uint16_t>(symbol_id);
    const bool exists = get_shape_by_id(h, object_id) || get_clip_by_id(h, object_id) ||
        get_text_field_by_id(h, object_id) || get_modifier_by_id(h, object_id);
    if (!exists) return 0;
    c->childrens[static_cast<size_t>(li)].id = object_id;
    h->owned_matrix_keys.clear();
    scffi::clear_cached_render_scenes(h);
    return 1;
}
int32_t sc_layer_delete(ScHandle* h, int32_t ci, int32_t li) {
    auto* clip = get_clip(h, ci);
    if (!h || !clip || li < 0 || static_cast<size_t>(li) >= clip->childrens.size()) return 0;
    try {
        MovieClipFrameElementsArray remaining;
        remaining.reserve(clip->frame_elements.size());
        size_t source_offset = 0;
        for (MovieClipFrame& frame : clip->frames) {
            const size_t original_count = frame.elements_count;
            if (source_offset > clip->frame_elements.size() ||
                original_count > clip->frame_elements.size() - source_offset) return 0;
            uint32_t kept = 0;
            for (size_t i = 0; i < original_count; ++i) {
                MovieClipFrameElement element = clip->frame_elements[source_offset + i];
                if (element.instance_index == static_cast<uint16_t>(li)) continue;
                if (element.instance_index > static_cast<uint16_t>(li)) --element.instance_index;
                remaining.emplace_back(element);
                ++kept;
            }
            frame.elements_count = kept;
            source_offset += original_count;
        }
        clip->frame_elements = std::move(remaining);
        clip->childrens.erase(clip->childrens.begin() + li);

        std::unordered_map<uint64_t, HiddenFrameElement> shifted_hidden;
        shifted_hidden.reserve(h->hidden_frame_elements.size());
        for (const auto& entry : h->hidden_frame_elements) {
            const int32_t entry_clip = static_cast<int32_t>(entry.first >> 32);
            const int32_t entry_frame = static_cast<int32_t>((entry.first >> 16) & 0xFFFF);
            int32_t entry_layer = static_cast<int32_t>(entry.first & 0xFFFF);
            if (entry_clip != ci) {
                shifted_hidden.emplace(entry.first, entry.second);
                continue;
            }
            if (entry_layer == li) continue;
            HiddenFrameElement hidden = entry.second;
            if (entry_layer > li) {
                --entry_layer;
                if (hidden.element.instance_index > static_cast<uint16_t>(li)) {
                    --hidden.element.instance_index;
                }
            }
            shifted_hidden.emplace(hidden_element_key(entry_clip, entry_frame, entry_layer), std::move(hidden));
        }
        h->hidden_frame_elements.swap(shifted_hidden);
        invalidate_frame_range_cache();
        h->owned_matrix_keys.clear();

        h->stage_bounds.clear();
        clear_cached_render_scenes(h);
        return 1;
    } catch (...) {
        g_last_error = "Could not delete the layer";
        return 0;
    }
}
int32_t sc_layer_visible(ScHandle* h, int32_t ci, int32_t fi, int32_t li) {
    auto* c = get_clip(h, ci); return c && li >= 0 && static_cast<size_t>(li) < c->childrens.size() && frame_layer_element(*c, fi, li) ? 1 : 0;
}
int32_t sc_layer_set_visible(ScHandle* h, int32_t ci, int32_t fi, int32_t li, int32_t visible) {
    auto* c = get_clip(h, ci);
    if (!c || fi < 0 || fi > 0xFFFF || li < 0 || li > 0xFFFF || static_cast<size_t>(li) >= c->childrens.size()) return 0;
    size_t offset = 0, count = 0; if (!frame_range(*c, fi, offset, count)) return 0;
    auto it = c->frame_elements.begin() + static_cast<std::ptrdiff_t>(offset);
    auto end = it + static_cast<std::ptrdiff_t>(count);
    auto found = std::find_if(it, end, [li](const MovieClipFrameElement& e) { return e.instance_index == li; });
    const uint64_t key = hidden_element_key(ci, fi, li);
    if (visible && found == end) {
        h->owned_matrix_keys.clear();
        MovieClipFrameElement element{};
        size_t display_position = count;
        auto hidden = h->hidden_frame_elements.find(key);
        if (hidden != h->hidden_frame_elements.end()) {
            element = hidden->second.element;
            display_position = std::min(hidden->second.display_position, count);
            h->hidden_frame_elements.erase(hidden);
        } else {
            element.instance_index = static_cast<uint16_t>(li);
            element.matrix_index = 0xFFFF;
            element.colorTransform_index = 0xFFFF;
        }
        c->frame_elements.insert(it + static_cast<std::ptrdiff_t>(display_position), element);
        c->frames[fi].elements_count++;
    } else if (!visible && found != end) {
        h->owned_matrix_keys.clear();
        HiddenFrameElement hidden;
        hidden.element = *found;
        hidden.display_position = static_cast<size_t>(std::distance(it, found));
        h->hidden_frame_elements[key] = hidden;
        c->frame_elements.erase(found);
        c->frames[fi].elements_count--;
    }
    invalidate_frame_range_cache();
    clear_cached_render_scenes(h);
    return 1;
}
int32_t sc_layer_move(ScHandle* h, int32_t ci, int32_t li, int32_t direction) {
    auto* c = get_clip(h, ci); if (!c || direction == 0) return 0;
    const int32_t target = li + (direction < 0 ? -1 : 1);
    if (li < 0 || target < 0 || static_cast<size_t>(li) >= c->childrens.size() || static_cast<size_t>(target) >= c->childrens.size()) return 0;
    size_t validated_elements = 0;
    for (const MovieClipFrame& frame : c->frames) {
        validated_elements += frame.elements_count;
        if (validated_elements > c->frame_elements.size()) return 0;
    }
    if (validated_elements != c->frame_elements.size()) return 0;
    std::swap(c->childrens[li], c->childrens[target]);
    for (auto& frameElement : c->frame_elements) {
        if (frameElement.instance_index == li) frameElement.instance_index = static_cast<uint16_t>(target);
        else if (frameElement.instance_index == target) frameElement.instance_index = static_cast<uint16_t>(li);
    }

    std::unordered_map<uint64_t, HiddenFrameElement> rekeyed;
    rekeyed.reserve(h->hidden_frame_elements.size());
    for (const auto& entry : h->hidden_frame_elements) {
        const uint64_t key = entry.first;
        const int32_t hidden_clip = static_cast<int32_t>((key >> 32) & 0xFFFF);
        const int32_t hidden_frame = static_cast<int32_t>((key >> 16) & 0xFFFF);
        int32_t hidden_layer = static_cast<int32_t>(key & 0xFFFF);
        HiddenFrameElement hidden = entry.second;
        if (hidden_clip == ci) {
            if (hidden_layer == li) hidden_layer = target;
            else if (hidden_layer == target) hidden_layer = li;
            hidden.element.instance_index = static_cast<uint16_t>(hidden_layer);
        }
        rekeyed.emplace(hidden_element_key(hidden_clip, hidden_frame, hidden_layer), hidden);
    }
    h->hidden_frame_elements.swap(rekeyed);

    size_t frameOffset = 0;
    for (const MovieClipFrame& frame : c->frames) {
        const size_t frameCount = frame.elements_count;
        if (frameOffset + frameCount > c->frame_elements.size()) return 0;
        auto first = c->frame_elements.begin() + static_cast<std::ptrdiff_t>(frameOffset);
        auto last = first + static_cast<std::ptrdiff_t>(frameCount);
        auto layerA = std::find_if(first, last, [li](const MovieClipFrameElement& e) { return e.instance_index == li; });
        auto layerB = std::find_if(first, last, [target](const MovieClipFrameElement& e) { return e.instance_index == target; });
        if (layerA != last && layerB != last) std::iter_swap(layerA, layerB);
        frameOffset += frameCount;
    }
    clear_cached_render_scenes(h);
    return target;
}

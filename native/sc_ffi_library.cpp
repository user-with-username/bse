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

namespace {
std::string layer_display_name(const DisplayObjectInstance& child, const ExportNameIndex& exports) {
    if (!child.name.empty()) return std::string(child.name.data(), child.name.length());
    return indexed_export_name(exports, child.id, "Object_");
}
}

int32_t sc_symbol_count(ScHandle* h) {
    if (!h) return 0;
    return static_cast<int32_t>(h->swf.shapes.size() + h->swf.movieclips.size() + h->swf.textfields.size() + h->swf.movieclip_modifiers.size());
}
int32_t sc_symbol_id(ScHandle* h, int32_t index) {
    if (!h || index < 0) return -1;
    size_t i = static_cast<size_t>(index);
    if (i < h->swf.shapes.size()) return h->swf.shapes[i].id;
    i -= h->swf.shapes.size();
    if (i < h->swf.movieclips.size()) return h->swf.movieclips[i].id;
    i -= h->swf.movieclips.size();
    if (i < h->swf.textfields.size()) return h->swf.textfields[i].id;
    i -= h->swf.textfields.size();
    if (i < h->swf.movieclip_modifiers.size()) return h->swf.movieclip_modifiers[i].id;
    return -1;
}
const char* sc_symbol_name(ScHandle* h, int32_t index) {
    const int32_t id = sc_symbol_id(h, index);
    if (id < 0) return "";
    const int32_t shape_count = static_cast<int32_t>(h->swf.shapes.size());
    const int32_t clip_count = static_cast<int32_t>(h->swf.movieclips.size());
    const int32_t text_count = static_cast<int32_t>(h->swf.textfields.size());
    const char* prefix = index < shape_count ? "shape_" :
        index < shape_count + clip_count ? "clip_" :
        index < shape_count + clip_count + text_count ? "text_" : "modifier_";
    return safe_name(export_name(h, static_cast<uint16_t>(id), prefix));
}
int32_t sc_symbol_kind(ScHandle* h, int32_t index) {
    if (!h || index < 0) return -1;
    if (static_cast<size_t>(index) < h->swf.shapes.size()) return 0;
    index -= static_cast<int32_t>(h->swf.shapes.size());
    if (static_cast<size_t>(index) < h->swf.movieclips.size()) return 1;
    index -= static_cast<int32_t>(h->swf.movieclips.size());
    if (static_cast<size_t>(index) < h->swf.textfields.size()) return 2;
    index -= static_cast<int32_t>(h->swf.textfields.size());
    return static_cast<size_t>(index) < h->swf.movieclip_modifiers.size() ? 3 : -1;
}
int32_t sc_symbols_copy(
    ScHandle* h, int32_t capacity, int32_t* ids, int32_t* kinds, int32_t* modifier_types, uint8_t* names, int32_t name_stride
) {
    try {
        if (!h || capacity < 0 || name_stride < 2) return -1;
        const size_t shape_count = h->swf.shapes.size();
        const size_t clip_count = h->swf.movieclips.size();
        const size_t text_count = h->swf.textfields.size();
        const size_t modifier_count = h->swf.movieclip_modifiers.size();
        const size_t count = shape_count + clip_count + text_count + modifier_count;
        if (static_cast<size_t>(capacity) < count ||
            (count > 0 && (!ids || !kinds || !modifier_types || !names))) return -2;
        const auto export_names = build_export_name_index(h->swf);
        size_t index = 0;
        for (const auto& shape : h->swf.shapes) {
            ids[index] = shape.id; kinds[index] = 0; modifier_types[index] = 0;
            write_name_slot(names + index * static_cast<size_t>(name_stride), name_stride,
                indexed_export_name(export_names, shape.id, "shape_"));
            ++index;
        }
        for (size_t i = 0; i < clip_count; ++i) {
            const auto& clip = h->swf.movieclips[i];
            ids[index] = clip.id; kinds[index] = 1; modifier_types[index] = 0;
            write_name_slot(names + index * static_cast<size_t>(name_stride), name_stride,
                indexed_export_name(export_names, clip.id, "clip_"));
            ++index;
        }
        for (const auto& field : h->swf.textfields) {
            ids[index] = field.id; kinds[index] = 2; modifier_types[index] = 0;
            write_name_slot(names + index * static_cast<size_t>(name_stride), name_stride,
                indexed_export_name(export_names, field.id, "text_"));
            ++index;
        }
        for (const auto& modifier : h->swf.movieclip_modifiers) {
            ids[index] = modifier.id; kinds[index] = 3; modifier_types[index] = static_cast<int32_t>(modifier.type);
            write_name_slot(names + index * static_cast<size_t>(name_stride), name_stride,
                indexed_export_name(export_names, modifier.id, "modifier_"));
            ++index;
        }
        return static_cast<int32_t>(count);
    } catch (...) { return -1; }
}
int32_t sc_movieclip_count(ScHandle* h) {
    if (!h) return 0;
    return static_cast<int32_t>(h->swf.movieclips.size());
}
int32_t sc_movieclip_id(ScHandle* h, int32_t i) { auto* c = get_clip(h, i); return c ? c->id : -1; }
const char* sc_movieclip_name(ScHandle* h, int32_t i) {
    auto* c = get_clip(h, i);
    if (!c) return "";
    return safe_name(export_name(h, c->id, "MovieClip_"));
}
int32_t sc_movieclip_fps(ScHandle* h, int32_t i) { auto* c = get_clip(h, i); return c ? c->frame_rate : 0; }
int32_t sc_movieclip_frame_count(ScHandle* h, int32_t i) { auto* c = get_clip(h, i); return c ? static_cast<int32_t>(c->frames.size()) : 0; }
int32_t sc_movieclip_layer_count(ScHandle* h, int32_t i) { auto* c = get_clip(h, i); return c ? static_cast<int32_t>(c->childrens.size()) : 0; }
int32_t sc_movieclips_copy(
    ScHandle* h, int32_t capacity, int32_t* ids, int32_t* fps,
    int32_t* frames, int32_t* layers, uint8_t* names, int32_t name_stride
) {
    try {
        if (!h || capacity < 0 || name_stride < 2) return -1;
        const size_t count = h->swf.movieclips.size();
        if (static_cast<size_t>(capacity) < count ||
            (count > 0 && (!ids || !fps || !frames || !layers || !names))) return -2;

        const auto export_names = build_export_name_index(h->swf);
        for (size_t i = 0; i < count; ++i) {
            const auto& clip = h->swf.movieclips[i];
            ids[i] = clip.id;
            fps[i] = clip.frame_rate;
            frames[i] = static_cast<int32_t>(clip.frames.size());
            layers[i] = static_cast<int32_t>(clip.childrens.size());
            write_name_slot(names + i * static_cast<size_t>(name_stride), name_stride,
                indexed_export_name(export_names, clip.id, "MovieClip_"));
        }
        return static_cast<int32_t>(count);
    } catch (...) { return -1; }
}
int32_t sc_layer_id(ScHandle* h, int32_t ci, int32_t li) {
    auto* c = get_clip(h, ci); return (!c || li < 0 || static_cast<size_t>(li) >= c->childrens.size()) ? -1 : c->childrens[li].id;
}
const char* sc_layer_name(ScHandle* h, int32_t ci, int32_t li) {
    auto* c = get_clip(h, ci);
    if (!c || li < 0 || static_cast<size_t>(li) >= c->childrens.size()) return "";
    const auto& child = c->childrens[li];
    const auto exports = build_export_name_index(h->swf);
    const std::string name = layer_display_name(child, exports);
    return safe_name(name);
}
int32_t sc_movieclip_layers_copy(
    ScHandle* h, int32_t ci, int32_t capacity,
    int32_t* ids, uint8_t* names, int32_t name_stride
) {
    try {
        auto* c = get_clip(h, ci);
        if (!c || capacity < 0 || name_stride < 2 || (!ids && !c->childrens.empty()) ||
            (!names && !c->childrens.empty())) return -1;
        const size_t count = c->childrens.size();
        if (static_cast<size_t>(capacity) < count) return -2;

        const auto export_names = build_export_name_index(h->swf);
        for (size_t i = 0; i < count; ++i) {
            const auto& child = c->childrens[i];
            ids[i] = static_cast<int32_t>(child.id);
            const std::string name = layer_display_name(child, export_names);
            write_name_slot(names + i * static_cast<size_t>(name_stride), static_cast<size_t>(name_stride), name);
        }
        return static_cast<int32_t>(count);
    } catch (...) {
        return -1;
    }
}
int32_t sc_movieclip_layers_copy_range(
    ScHandle* h, int32_t ci, int32_t start, int32_t capacity,
    int32_t* ids, uint8_t* names, int32_t name_stride
) {
    try {
        auto* c = get_clip(h, ci);
        if (!c || start < 0 || capacity < 0 || name_stride < 2) return -1;
        const size_t count = c->childrens.size();
        const size_t begin = static_cast<size_t>(start);
        if (begin > count || (capacity > 0 && (!ids || !names))) return -1;
        const size_t end = std::min(count, begin + static_cast<size_t>(capacity));
        if (begin == end) return 0;

        const bool has_unnamed = std::any_of(
            c->childrens.begin() + static_cast<std::ptrdiff_t>(begin),
            c->childrens.begin() + static_cast<std::ptrdiff_t>(end),
            [](const DisplayObjectInstance& child) { return child.name.empty(); });
        const ExportNameIndex export_names = has_unnamed
            ? build_export_name_index(h->swf)
            : ExportNameIndex{};
        for (size_t i = begin; i < end; ++i) {
            const auto& child = c->childrens[i];
            ids[i - begin] = static_cast<int32_t>(child.id);
            const std::string name = layer_display_name(child, export_names);
            write_name_slot(names + (i - begin) * static_cast<size_t>(name_stride),
                static_cast<size_t>(name_stride), name);
        }
        return static_cast<int32_t>(end - begin);
    } catch (...) {
        return -1;
    }
}

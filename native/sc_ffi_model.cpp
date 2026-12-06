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

namespace scffi {
namespace {
struct FrameRangeCacheEntry {
    const void* frames_data = nullptr;
    const void* elements_data = nullptr;
    size_t frame_count = 0;
    size_t element_count = 0;
    std::vector<size_t> prefix_offsets;
};
std::mutex g_frame_range_cache_mutex;
std::unordered_map<const MovieClip*, FrameRangeCacheEntry> g_frame_range_cache;
}
MovieClip* get_clip(ScHandle* handle, int32_t index) {
    if (!handle || index < 0) return nullptr;
    if (static_cast<size_t>(index) >= handle->swf.movieclips.size()) return nullptr;
    return &handle->swf.movieclips[static_cast<size_t>(index)];
}

void rebuild_symbol_indices(ScHandle* handle) {
    if (!handle) return;
    handle->shape_indices.clear();
    handle->movieclip_indices.clear();
    handle->textfield_indices.clear();
    handle->shape_indices.reserve(handle->swf.shapes.size());
    handle->movieclip_indices.reserve(handle->swf.movieclips.size());
    handle->textfield_indices.reserve(handle->swf.textfields.size());
    for (size_t i = 0; i < handle->swf.shapes.size(); ++i) {
        handle->shape_indices.emplace(handle->swf.shapes[i].id, i);
    }
    for (size_t i = 0; i < handle->swf.movieclips.size(); ++i) {
        handle->movieclip_indices.emplace(handle->swf.movieclips[i].id, i);
    }
    for (size_t i = 0; i < handle->swf.textfields.size(); ++i) {
        handle->textfield_indices.emplace(handle->swf.textfields[i].id, i);
    }
}

Shape* get_shape_by_id(ScHandle* handle, uint16_t id) {
    if (!handle) return nullptr;
    const auto found = handle->shape_indices.find(id);
    if (found == handle->shape_indices.end() || found->second >= handle->swf.shapes.size()) return nullptr;
    return &handle->swf.shapes[found->second];
}

MovieClip* get_clip_by_id(ScHandle* handle, uint16_t id) {
    if (!handle) return nullptr;
    const auto found = handle->movieclip_indices.find(id);
    if (found == handle->movieclip_indices.end() || found->second >= handle->swf.movieclips.size()) return nullptr;
    return &handle->swf.movieclips[found->second];
}

std::string export_name(ScHandle* handle, uint16_t id, const char* fallback_prefix) {
    for (const ExportName& item : handle->swf.exports) {
        if (item.id == id && !item.name.empty()) return std::string(item.name.data(), item.name.length());
    }
    return std::string(fallback_prefix) + std::to_string(id);
}

ExportNameIndex build_export_name_index(const SupercellSWF& swf) {
    ExportNameIndex result;
    result.reserve(swf.exports.size());
    for (const ExportName& item : swf.exports) {
        if (!item.name.empty() && result.find(item.id) == result.end()) {
            result.emplace(item.id, std::string(item.name.data(), item.name.length()));
        }
    }
    return result;
}

std::string indexed_export_name(const ExportNameIndex& index, uint16_t id, const char* prefix) {
    const auto found = index.find(id);
    return found == index.end() ? std::string(prefix) + std::to_string(id) : found->second;
}

void write_name_slot(uint8_t* output, size_t stride, const std::string& name) {
    const size_t length = std::min(name.size(), stride - 1);
    if (length > 0) std::memcpy(output, name.data(), length);
    output[length] = 0;
}

void invalidate_frame_range_cache() {
    std::lock_guard<std::mutex> lock(g_frame_range_cache_mutex);
    g_frame_range_cache.clear();
}

bool frame_range(const MovieClip& clip, int32_t frame_index, size_t& offset, size_t& count) {
    if (frame_index < 0 || static_cast<size_t>(frame_index) >= clip.frames.size()) return false;

    std::lock_guard<std::mutex> lock(g_frame_range_cache_mutex);
    auto found = g_frame_range_cache.find(&clip);
    if (found == g_frame_range_cache.end() ||
        found->second.frames_data != clip.frames.data() ||
        found->second.elements_data != clip.frame_elements.data() ||
        found->second.frame_count != clip.frames.size() ||
        found->second.element_count != clip.frame_elements.size()) {
        FrameRangeCacheEntry entry;
        entry.frames_data = clip.frames.data();
        entry.elements_data = clip.frame_elements.data();
        entry.frame_count = clip.frames.size();
        entry.element_count = clip.frame_elements.size();
        entry.prefix_offsets.resize(clip.frames.size() + 1, 0);
        for (size_t i = 0; i < clip.frames.size(); ++i) {
            entry.prefix_offsets[i + 1] = entry.prefix_offsets[i] + clip.frames[i].elements_count;
        }
        found = g_frame_range_cache.insert_or_assign(&clip, std::move(entry)).first;
    }

    offset = found->second.prefix_offsets[static_cast<size_t>(frame_index)];
    count = clip.frames[static_cast<size_t>(frame_index)].elements_count;
    return offset <= clip.frame_elements.size() && count <= clip.frame_elements.size() - offset;
}

MovieClipFrameElement* frame_layer_element(MovieClip& clip, int32_t frame_index, int32_t layer_index) {
    size_t offset = 0, count = 0;
    if (!frame_range(clip, frame_index, offset, count)) return nullptr;
    for (size_t i = 0; i < count; i++) {
        auto& element = clip.frame_elements[offset + i];
        if (element.instance_index == layer_index) return &element;
    }
    return nullptr;
}

Matrix2D identity_matrix() {
    Matrix2D m;
    m.a = 1.f; m.b = 0.f; m.c = 0.f; m.d = 1.f; m.tx = 0.f; m.ty = 0.f;
    return m;
}

Matrix2D layer_matrix(ScHandle* handle, MovieClip& clip, const MovieClipFrameElement& element) {
    Matrix2D m = identity_matrix();
    if (element.matrix_index == 0xFFFF || clip.bank_index >= handle->swf.matrixBanks.size()) return m;
    auto& bank = handle->swf.matrixBanks[clip.bank_index];
    if (element.matrix_index < bank.matrices.size()) m = bank.matrices[element.matrix_index];
    return m;
}

TextField* get_text_field_by_id(ScHandle* handle, uint16_t id) {
    if (!handle) return nullptr;
    const auto found = handle->textfield_indices.find(id);
    if (found == handle->textfield_indices.end() || found->second >= handle->swf.textfields.size()) return nullptr;
    return &handle->swf.textfields[found->second];
}

MovieClipModifier* get_modifier_by_id(ScHandle* handle, uint16_t id) {
    if (!handle) return nullptr;
    auto found = std::find_if(handle->swf.movieclip_modifiers.begin(), handle->swf.movieclip_modifiers.end(),
        [id](const MovieClipModifier& item) { return item.id == id; });
    return found == handle->swf.movieclip_modifiers.end() ? nullptr : &*found;
}
}

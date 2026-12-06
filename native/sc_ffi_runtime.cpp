#include "sc_ffi_internal.h"

#include <algorithm>
#include <cstring>
#include <stdexcept>

using namespace sc::flash;

namespace scffi {
thread_local std::string g_last_error;
thread_local std::string g_return_string;
std::mutex g_open_tasks_mutex;
std::mutex g_open_load_mutex;
std::unordered_map<int32_t, std::shared_ptr<ScOpenTask>> g_open_tasks;
std::atomic<int32_t> g_next_open_task_id{1};

SWFString make_limited_swf_string(const char* value) {
    std::string text = value ? value : "";

    if (text.size() > 254) {
        size_t end = 254;
        while (end > 0 && end < text.size() &&
               (static_cast<unsigned char>(text[end]) & 0xC0) == 0x80) {
            --end;
        }
        text.resize(end);
    }

    return SWFString(text);
}

std::string unique_export_name(SupercellSWF& swf, const std::string& requested) {
    const std::string base = requested.empty() ? "Imported" : requested;
    std::string candidate = base;
    uint32_t suffix = 2;
    while (swf.GetExportName(make_limited_swf_string(candidate.c_str()))) {
        candidate = base + "_" + std::to_string(suffix++);
    }
    return candidate;
}

uint16_t next_display_object_id(const SupercellSWF& swf) {
    uint32_t max_id = 0;
    for (const auto& item : swf.shapes) max_id = std::max<uint32_t>(max_id, item.id);
    for (const auto& item : swf.movieclips) max_id = std::max<uint32_t>(max_id, item.id);
    for (const auto& item : swf.textfields) max_id = std::max<uint32_t>(max_id, item.id);
    for (const auto& item : swf.movieclip_modifiers) max_id = std::max<uint32_t>(max_id, item.id);
    if (max_id >= 0xFFFE) throw std::runtime_error("No free display object IDs remain");
    return static_cast<uint16_t>(max_id + 1);
}

uint64_t hidden_element_key(int32_t clip_index, int32_t frame_index, int32_t layer_index) {
    return (static_cast<uint64_t>(static_cast<uint32_t>(clip_index)) << 32) |
           (static_cast<uint64_t>(static_cast<uint16_t>(frame_index)) << 16) |
           static_cast<uint16_t>(layer_index);
}

uint64_t owned_matrix_key(uint32_t bank_index, uint16_t matrix_index) {
    return (static_cast<uint64_t>(bank_index) << 16) | matrix_index;
}

void shift_hidden_frames(ScHandle* handle, int32_t clip_index, int32_t frame_index, bool duplicate) {
    std::unordered_map<uint64_t, HiddenFrameElement> shifted;
    shifted.reserve(handle->hidden_frame_elements.size() * 2 + 1);
    for (const auto& entry : handle->hidden_frame_elements) {
        const uint64_t key = entry.first;
        const int32_t clip = static_cast<int32_t>(key >> 32);
        const int32_t frame = static_cast<int32_t>((key >> 16) & 0xFFFF);
        const int32_t layer = static_cast<int32_t>(key & 0xFFFF);
        if (clip != clip_index) {
            shifted.emplace(key, entry.second);
            continue;
        }
        if (duplicate && frame == frame_index) {
            shifted.emplace(hidden_element_key(clip, frame_index + 1, layer), entry.second);
        }
        if (!duplicate && frame == frame_index) continue;
        const int32_t new_frame = frame > frame_index ? frame + (duplicate ? 1 : -1) : frame;
        shifted.emplace(hidden_element_key(clip, new_frame, layer), entry.second);
    }
    handle->hidden_frame_elements.swap(shifted);
}

const char* safe_name(const std::string& value) {
    g_return_string = value;
    return g_return_string.c_str();
}

}

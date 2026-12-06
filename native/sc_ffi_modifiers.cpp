#include "sc_ffi_internal.h"

#include <algorithm>
#include <string>

using namespace sc::flash;
using namespace scffi;

namespace {
bool valid_modifier_type(int32_t type) {
    return type == static_cast<int32_t>(MovieClipModifier::Type::Mask) ||
           type == static_cast<int32_t>(MovieClipModifier::Type::Masked) ||
           type == static_cast<int32_t>(MovieClipModifier::Type::Unmasked);
}
}

int32_t sc_movieclip_modifier_set_type(ScHandle* handle, int32_t symbol_id, int32_t modifier_type) {
    if (!handle || symbol_id < 0 || symbol_id > 0xFFFF || !valid_modifier_type(modifier_type)) return 0;
    MovieClipModifier* modifier = get_modifier_by_id(handle, static_cast<uint16_t>(symbol_id));
    if (!modifier) return 0;
    modifier->type = static_cast<MovieClipModifier::Type>(modifier_type);
    clear_cached_render_scenes(handle);
    return 1;
}

int32_t sc_create_movieclip_modifier(ScHandle* handle, int32_t clip_index, int32_t frame_index,
                                     int32_t modifier_type, const char* name) {
    if (!handle || !name || !*name || !valid_modifier_type(modifier_type)) return -1;
    MovieClip* clip = get_clip(handle, clip_index);
    size_t offset = 0, count = 0;
    if (!clip || !frame_range(*clip, frame_index, offset, count)) return -1;
    try {
        const uint16_t id = next_display_object_id(handle->swf);
        const std::string unique_name = unique_export_name(handle->swf, name);
        MovieClipModifier modifier;
        modifier.id = id;
        modifier.type = static_cast<MovieClipModifier::Type>(modifier_type);
        handle->swf.movieclip_modifiers.push_back(modifier);
        handle->swf.CreateExportName(make_limited_swf_string(unique_name.c_str()), id);
        const int32_t added = sc_layer_add(handle, clip_index, frame_index, id, unique_name.c_str());
        if (added < 0) {
            handle->swf.movieclip_modifiers.pop_back();
            handle->swf.exports.erase(std::remove_if(handle->swf.exports.begin(), handle->swf.exports.end(),
                [id](const ExportName& item) { return item.id == id; }), handle->swf.exports.end());
            return -1;
        }
        clear_cached_render_scenes(handle);
        return id;
    } catch (const std::exception& e) {
        g_last_error = e.what();
        return -1;
    } catch (...) {
        g_last_error = "Could not create MovieClip modifier";
        return -1;
    }
}

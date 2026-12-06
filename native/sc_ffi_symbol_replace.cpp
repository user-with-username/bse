#include "sc_ffi_internal.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <limits>
#include <memory>
#include <mutex>
#include <stdexcept>
#include <string>
#include <thread>
#include <unordered_map>
#include <unordered_set>
#include <utility>
#include <vector>

using namespace sc::flash;
using namespace scffi;

int32_t sc_replace_symbol_contents(ScHandle* h, int32_t target_symbol_id, int32_t source_symbol_id) {
    if (!h || target_symbol_id < 0 || target_symbol_id > 0xFFFF ||
        source_symbol_id < 0 || source_symbol_id > 0xFFFF) {
        g_last_error = "Invalid symbol ID";
        return 0;
    }

    const uint16_t target_id = static_cast<uint16_t>(target_symbol_id);
    const uint16_t source_id = static_cast<uint16_t>(source_symbol_id);
    if (target_id == source_id) return 1;

    try {

        Shape* target_shape = get_shape_by_id(h, target_id);
        Shape* source_shape = get_shape_by_id(h, source_id);
        if (target_shape || source_shape) {
            if (!target_shape || !source_shape) {
                g_last_error = "Source and target symbols must have the same type";
                return 0;
            }
            ShapeDrawBitmapCommandArray commands = source_shape->commands;
            target_shape->commands = std::move(commands);
            build_sprites(h);
            h->stage_bounds.clear();
            h->owned_matrix_keys.clear();
            return 1;
        }

        MovieClip* target_clip = get_clip_by_id(h, target_id);
        MovieClip* source_clip = get_clip_by_id(h, source_id);
        if (target_clip || source_clip) {
            if (!target_clip || !source_clip) {
                g_last_error = "Source and target must be editable MovieClips";
                return 0;
            }

            MovieClip replacement = *source_clip;
            replacement.id = target_id;

            for (DisplayObjectInstance& child : replacement.childrens) {
                if (child.id == source_id) child.id = target_id;
            }

            int32_t target_clip_index = -1;
            for (size_t i = 0; i < h->swf.movieclips.size(); ++i) {
                if (h->swf.movieclips[i].id == target_id) {
                    target_clip_index = static_cast<int32_t>(i);
                    break;
                }
            }
            if (target_clip_index < 0) return 0;

            *target_clip = std::move(replacement);
            invalidate_frame_range_cache();

            std::unordered_map<uint64_t, HiddenFrameElement> kept_hidden;
            kept_hidden.reserve(h->hidden_frame_elements.size());
            for (const auto& entry : h->hidden_frame_elements) {
                const int32_t clip_index = static_cast<int32_t>(entry.first >> 32);
                if (clip_index != target_clip_index) kept_hidden.emplace(entry.first, entry.second);
            }
            h->hidden_frame_elements.swap(kept_hidden);
            h->owned_matrix_keys.clear();

            h->stage_bounds.clear();
            return 1;
        }

        MovieClipModifier* target_modifier = get_modifier_by_id(h, target_id);
        MovieClipModifier* source_modifier = get_modifier_by_id(h, source_id);
        if (target_modifier || source_modifier) {
            if (!target_modifier || !source_modifier) {
                g_last_error = "Source and target symbols must have the same type";
                return 0;
            }
            target_modifier->type = source_modifier->type;
            h->stage_bounds.clear();
            return 1;
        }

        TextField* target_text = get_text_field_by_id(h, target_id);
        TextField* source_text = get_text_field_by_id(h, source_id);
        if (target_text || source_text) {
            if (!target_text || !source_text) {
                g_last_error = "Source and target symbols must have the same type";
                return 0;
            }
            TextField replacement = *source_text;
            replacement.id = target_id;
            *target_text = std::move(replacement);
            h->stage_bounds.clear();
            return 1;
        }

        g_last_error = "Could not find source or target symbol";
        return 0;
    } catch (const std::exception& e) {
        g_last_error = e.what();
        return 0;
    } catch (...) {
        g_last_error = "Could not replace symbol contents";
        return 0;
    }
}

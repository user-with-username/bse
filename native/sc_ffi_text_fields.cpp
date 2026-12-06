#include "sc_ffi_render_internal.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <limits>
#include <string>
#include <vector>

using namespace sc::flash;
using namespace scffi;
using namespace scffi::render;

namespace {
struct TextFieldPlacement {
    uint16_t id = 0;
    int32_t root_layer_index = -1;
    Matrix2D matrix;
    int32_t mask_index = -1;
    float multiply_r = 1.f;
    float multiply_g = 1.f;
    float multiply_b = 1.f;
    float alpha = 1.f;
    float add_r = 0.f;
    float add_g = 0.f;
    float add_b = 0.f;
};

void collect_text_fields(ScHandle* handle, MovieClip& clip, int32_t frame_index,
                         const Matrix2D& parent, const ColorTransform* inherited_color,
                         int depth, int32_t root_layer_index, int32_t inherited_mask,
                         int32_t target_mask, int32_t& next_mask_index,
                         std::vector<TextFieldPlacement>& output) {
    if (depth > kMaxMovieClipNestingDepth || clip.frames.empty()) return;
    const int32_t frame = (frame_index % static_cast<int32_t>(clip.frames.size()) +
                           static_cast<int32_t>(clip.frames.size())) % static_cast<int32_t>(clip.frames.size());
    size_t offset = 0, count = 0;
    if (!frame_range(clip, frame, offset, count)) return;
    MatrixBank* bank = clip.bank_index < handle->swf.matrixBanks.size()
        ? &handle->swf.matrixBanks[clip.bank_index] : nullptr;

    int32_t active_mask = target_mask >= 0 ? -1 : inherited_mask;
    int32_t previous_mask = -1;
    bool capture_next_as_mask = false;

    for (size_t i = 0; i < count; ++i) {
        const MovieClipFrameElement& element = clip.frame_elements[offset + i];
        if (element.instance_index >= clip.childrens.size()) continue;
        const DisplayObjectInstance& instance = clip.childrens[element.instance_index];

        if (MovieClipModifier* modifier = get_modifier_by_id(handle, instance.id)) {
            if (target_mask >= 0) continue;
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

        Matrix2D local = identity_matrix();
        if (bank && element.matrix_index != 0xFFFF && element.matrix_index < bank->matrices.size()) {
            local = bank->matrices[element.matrix_index];
        }
        const Matrix2D combined = multiply_matrix(parent, local);
        const ColorTransform* local_color = nullptr;
        if (bank && element.colorTransform_index != 0xFFFF &&
            element.colorTransform_index < bank->color_transforms.size()) {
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

        int32_t child_target_mask = target_mask;
        int32_t child_active_mask = active_mask;
        if (capture_next_as_mask && target_mask < 0) {
            child_target_mask = next_mask_index++;
            child_active_mask = -1;
            previous_mask = child_target_mask;
        }
        capture_next_as_mask = false;

        if (TextField* field = get_text_field_by_id(handle, instance.id)) {

            if (child_target_mask >= 0 || target_mask >= 0) continue;
            TextFieldPlacement placement;
            placement.id = instance.id;
            placement.root_layer_index = depth == 0
                ? static_cast<int32_t>(element.instance_index) : root_layer_index;
            placement.matrix = combined;
            placement.mask_index = child_active_mask;
            if (color) {
                placement.multiply_r = color->multiply.r / 255.f;
                placement.multiply_g = color->multiply.g / 255.f;
                placement.multiply_b = color->multiply.b / 255.f;
                placement.alpha = color->alpha / 255.f;
                placement.add_r = color->add.r;
                placement.add_g = color->add.g;
                placement.add_b = color->add.b;
            }
            output.emplace_back(placement);
        } else if (MovieClip* nested = get_clip_by_id(handle, instance.id)) {
            const int parent_rate = std::max<int>(1, clip.frame_rate);
            const int nested_frame = static_cast<int>(std::floor(
                frame * nested->frame_rate / static_cast<float>(parent_rate)));
            const int32_t child_root_layer_index = depth == 0
                ? static_cast<int32_t>(element.instance_index) : root_layer_index;
            collect_text_fields(handle, *nested, nested_frame, combined, color, depth + 1,
                child_root_layer_index,
                child_target_mask >= 0 ? inherited_mask : child_active_mask,
                child_target_mask, next_mask_index, output);
        } else {

        }
    }
}
std::string text_field_string(const TextField& field, int which) {
    switch (which) {
        case 0: return field.text.string();
        case 1: return field.font_name.string();
        case 2: return field.typography_file.string();
        default: return {};
    }
}
}

int32_t sc_render_text_field_count(ScHandle* handle, int32_t clip_index, int32_t frame_index) {
    MovieClip* clip = get_clip(handle, clip_index);
    if (!clip) return -1;
    try {
        std::vector<TextFieldPlacement> placements;
        int32_t next_mask_index = 0;
        collect_text_fields(handle, *clip, frame_index, identity_matrix(), nullptr, 0, -1, -1, -1, next_mask_index, placements);
        return static_cast<int32_t>(placements.size());
    } catch (...) {
        return -1;
    }
}

int32_t sc_render_text_fields_copy(ScHandle* handle, int32_t clip_index, int32_t frame_index,
                                   int32_t capacity, int32_t* ids, float* matrices15) {
    MovieClip* clip = get_clip(handle, clip_index);
    if (!clip || capacity < 0) return -1;
    try {
        std::vector<TextFieldPlacement> placements;
        int32_t next_mask_index = 0;
        collect_text_fields(handle, *clip, frame_index, identity_matrix(), nullptr, 0, -1, -1, -1, next_mask_index, placements);
        if (static_cast<size_t>(capacity) < placements.size() ||
            (!placements.empty() && (!ids || !matrices15))) return -2;
        for (size_t i = 0; i < placements.size(); ++i) {
            const TextFieldPlacement& item = placements[i];
            ids[i] = item.id;
            float* values = matrices15 + i * 15;
            values[0] = item.matrix.a;
            values[1] = item.matrix.b;
            values[2] = item.matrix.c;
            values[3] = item.matrix.d;
            values[4] = item.matrix.tx;
            values[5] = item.matrix.ty;
            values[6] = item.multiply_r;
            values[7] = item.multiply_g;
            values[8] = item.multiply_b;
            values[9] = item.alpha;
            values[10] = item.add_r;
            values[11] = item.add_g;
            values[12] = item.add_b;
            values[13] = static_cast<float>(item.mask_index);
            values[14] = static_cast<float>(item.root_layer_index);
        }
        return static_cast<int32_t>(placements.size());
    } catch (...) {
        return -1;
    }
}

int32_t sc_text_field_get_info(ScHandle* handle, int32_t symbol_id, float* bounds4,
                               int32_t* attributes5, uint32_t* colors2, float* bend_angle) {
    if (!handle || symbol_id < 0 || symbol_id > 0xFFFF || !bounds4 || !attributes5 || !colors2 || !bend_angle) return 0;
    TextField* field = get_text_field_by_id(handle, static_cast<uint16_t>(symbol_id));
    if (!field) return 0;
    constexpr float twip_to_scene = 0.05f;
    bounds4[0] = std::min(field->left, field->right) * twip_to_scene;
    bounds4[1] = std::min(field->top, field->bottom) * twip_to_scene;
    bounds4[2] = std::max(field->left, field->right) * twip_to_scene;
    bounds4[3] = std::max(field->top, field->bottom) * twip_to_scene;
    attributes5[0] = field->font_size;
    attributes5[1] = field->style.flags();
    attributes5[2] = static_cast<int32_t>(field->font_horizontal_align);
    attributes5[3] = static_cast<int32_t>(field->font_vertical_align);
    attributes5[4] = field->outline_angle;
    colors2[0] = field->font_color.as_value();
    colors2[1] = field->outline_color.as_value();
    *bend_angle = field->bend_angle * (360.f / static_cast<float>(std::numeric_limits<int16_t>::max()));
    return 1;
}

int32_t sc_text_field_get_string(ScHandle* handle, int32_t symbol_id, int32_t which,
                                 char* output, int32_t capacity) {
    if (!handle || symbol_id < 0 || symbol_id > 0xFFFF || which < 0 || which > 2 || capacity < 0 ||
        (capacity > 0 && !output)) return -1;
    TextField* field = get_text_field_by_id(handle, static_cast<uint16_t>(symbol_id));
    if (!field) return -1;
    try {
        const std::string value = text_field_string(*field, which);
        if (capacity > 0) {
            const size_t copied = std::min(value.size(), static_cast<size_t>(capacity - 1));
            if (copied > 0) std::memcpy(output, value.data(), copied);
            output[copied] = '\0';
        }
        return static_cast<int32_t>(value.size());
    } catch (...) {
        return -1;
    }
}

namespace {
int16_t scene_to_twips(float value) {
    if (!std::isfinite(value)) return 0;
    const double converted = std::round(static_cast<double>(value) * 20.0);
    return static_cast<int16_t>(std::clamp(converted,
        static_cast<double>(std::numeric_limits<int16_t>::min()),
        static_cast<double>(std::numeric_limits<int16_t>::max())));
}
}

int32_t sc_text_field_set_info(ScHandle* handle, int32_t symbol_id, const float* bounds4,
                               const int32_t* attributes5, const uint32_t* colors2, float bend_angle) {
    if (!handle || symbol_id < 0 || symbol_id > 0xFFFF || !bounds4 || !attributes5 || !colors2 ||
        !std::isfinite(bend_angle)) return 0;
    TextField* field = get_text_field_by_id(handle, static_cast<uint16_t>(symbol_id));
    if (!field) return 0;
    try {
        field->left = scene_to_twips(bounds4[0]);
        field->top = scene_to_twips(bounds4[1]);
        field->right = scene_to_twips(bounds4[2]);
        field->bottom = scene_to_twips(bounds4[3]);
        field->font_size = static_cast<uint8_t>(std::clamp(attributes5[0], 0, 255));
        field->style = TextFieldStyle(static_cast<uint16_t>(std::clamp(attributes5[1], 0, 255)));
        field->font_horizontal_align = static_cast<TextField::Align>(std::clamp(attributes5[2], 0, 3));
        field->font_vertical_align = static_cast<TextField::Align>(std::clamp(attributes5[3], 0, 3));
        field->outline_angle = attributes5[4];
        field->font_color.set_value(colors2[0]);
        field->outline_color.set_value(colors2[1]);
        field->bend_angle = std::clamp(bend_angle, -360.f, 360.f) *
            (static_cast<float>(std::numeric_limits<int16_t>::max()) / 360.f);
        scffi::clear_cached_render_scenes(handle);
        return 1;
    } catch (...) {
        return 0;
    }
}

int32_t sc_text_field_set_string(ScHandle* handle, int32_t symbol_id, int32_t which, const char* value) {
    if (!handle || symbol_id < 0 || symbol_id > 0xFFFF || which < 0 || which > 2 || !value) return 0;
    TextField* field = get_text_field_by_id(handle, static_cast<uint16_t>(symbol_id));
    if (!field) return 0;
    try {
        const SWFString limited = make_limited_swf_string(value);
        switch (which) {
            case 0: field->text = limited; break;
            case 1: field->font_name = limited; break;
            case 2: field->typography_file = limited; break;
            default: return 0;
        }
        scffi::clear_cached_render_scenes(handle);
        return 1;
    } catch (...) {
        return 0;
    }
}

int32_t sc_create_text_field(ScHandle* handle, int32_t clip_index, int32_t frame_index, const char* name) {
    if (!handle || !name || !*name) return -1;
    MovieClip* clip = get_clip(handle, clip_index);
    size_t offset = 0, count = 0;
    if (!clip || !frame_range(*clip, frame_index, offset, count)) return -1;
    try {
        const uint16_t id = next_display_object_id(handle->swf);
        const std::string unique_name = unique_export_name(handle->swf, name);
        TextField field;
        field.id = id;
        field.text = make_limited_swf_string("New text");
        field.font_name = make_limited_swf_string("Arial");
        field.font_color = wk::ColorRGBA(32, 32, 32, 255);
        field.font_size = 24;
        field.left = 0;
        field.top = 0;
        field.right = 2400;
        field.bottom = 800;
        field.style.set_multiline(true);
        handle->swf.textfields.push_back(field);
        handle->swf.CreateExportName(make_limited_swf_string(unique_name.c_str()), id);
        rebuild_symbol_indices(handle);
        const int32_t added = sc_layer_add(handle, clip_index, frame_index, id, unique_name.c_str());
        if (added < 0) {
            handle->swf.textfields.pop_back();
            handle->swf.exports.erase(std::remove_if(handle->swf.exports.begin(), handle->swf.exports.end(),
                [id](const ExportName& item) { return item.id == id; }), handle->swf.exports.end());
            rebuild_symbol_indices(handle);
            return -1;
        }
        scffi::clear_cached_render_scenes(handle);
        return id;
    } catch (const std::exception& e) {
        g_last_error = e.what();
        return -1;
    } catch (...) {
        g_last_error = "Could not create TextField";
        return -1;
    }
}

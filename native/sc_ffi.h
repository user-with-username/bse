#pragma once

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#if defined(_WIN32)
#define SC_API __declspec(dllexport)
#else
#define SC_API __attribute__((visibility("default")))
#endif

typedef struct ScHandle ScHandle;

SC_API ScHandle* sc_open(const char* path, const char** error);

SC_API int32_t sc_open_start(const char* path, const char** error);
SC_API int32_t sc_open_status(int32_t task_id);
SC_API ScHandle* sc_open_finish(int32_t task_id, const char** error);
SC_API void sc_close(ScHandle* handle);

SC_API int32_t sc_document_format(ScHandle* handle);
SC_API int32_t sc_document_sc2_version(ScHandle* handle);
SC_API int32_t sc_document_has_lowres_textures(ScHandle* handle);
SC_API uint32_t sc_document_save_flags(ScHandle* handle);
SC_API int32_t sc_document_save_compression(ScHandle* handle);
SC_API int32_t sc_save_configure(ScHandle* handle, int32_t compression, int32_t sc2_version, uint32_t flags);
SC_API int32_t sc_save(ScHandle* handle, const char* path, const char** error);

SC_API int32_t sc_save_start(ScHandle* handle, const char* path, const char** error);
SC_API int32_t sc_save_status(ScHandle* handle, int32_t task_id);
SC_API const char* sc_save_error(ScHandle* handle, int32_t task_id);
SC_API void sc_save_release(ScHandle* handle, int32_t task_id);

SC_API int32_t sc_sprite_count(ScHandle* handle);
SC_API const char* sc_sprite_name(ScHandle* handle, int32_t index);
SC_API int32_t sc_sprite_width(ScHandle* handle, int32_t index);
SC_API int32_t sc_sprite_height(ScHandle* handle, int32_t index);
SC_API uint8_t* sc_sprite_rgba(ScHandle* handle, int32_t index, int32_t* width, int32_t* height);

SC_API int32_t sc_symbol_count(ScHandle* handle);
SC_API int32_t sc_symbol_id(ScHandle* handle, int32_t index);
SC_API const char* sc_symbol_name(ScHandle* handle, int32_t index);
SC_API int32_t sc_symbol_kind(ScHandle* handle, int32_t index);

SC_API int32_t sc_symbols_copy(ScHandle* handle, int32_t capacity, int32_t* ids, int32_t* kinds, int32_t* modifier_types, uint8_t* names, int32_t name_stride);

SC_API int32_t sc_movieclip_count(ScHandle* handle);
SC_API int32_t sc_movieclip_id(ScHandle* handle, int32_t clip_index);
SC_API const char* sc_movieclip_name(ScHandle* handle, int32_t clip_index);
SC_API int32_t sc_movieclip_fps(ScHandle* handle, int32_t clip_index);
SC_API int32_t sc_movieclip_frame_count(ScHandle* handle, int32_t clip_index);
SC_API int32_t sc_movieclip_layer_count(ScHandle* handle, int32_t clip_index);
SC_API int32_t sc_movieclips_copy(ScHandle* handle, int32_t capacity, int32_t* ids, int32_t* fps, int32_t* frames, int32_t* layers, uint8_t* names, int32_t name_stride);
SC_API int32_t sc_layer_id(ScHandle* handle, int32_t clip_index, int32_t layer_index);
SC_API const char* sc_layer_name(ScHandle* handle, int32_t clip_index, int32_t layer_index);

SC_API int32_t sc_movieclip_layers_copy(ScHandle* handle, int32_t clip_index, int32_t capacity, int32_t* ids, uint8_t* names, int32_t name_stride);

SC_API int32_t sc_movieclip_layers_copy_range(ScHandle* handle, int32_t clip_index, int32_t start, int32_t capacity, int32_t* ids, uint8_t* names, int32_t name_stride);
SC_API int32_t sc_layer_set_name(ScHandle* handle, int32_t clip_index, int32_t layer_index, const char* name);
SC_API int32_t sc_layer_add(ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t symbol_id, const char* layer_name);
SC_API int32_t sc_layer_replace_symbol(ScHandle* handle, int32_t clip_index, int32_t layer_index, int32_t symbol_id);
SC_API int32_t sc_layer_delete(ScHandle* handle, int32_t clip_index, int32_t layer_index);
SC_API int32_t sc_layer_visible(ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t layer_index);
SC_API int32_t sc_layer_set_visible(ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t layer_index, int32_t visible);
SC_API int32_t sc_layer_move(ScHandle* handle, int32_t clip_index, int32_t layer_index, int32_t direction);

SC_API int32_t sc_frame_label(ScHandle* handle, int32_t clip_index, int32_t frame_index, char* output, int32_t capacity);
SC_API int32_t sc_frame_set_label(ScHandle* handle, int32_t clip_index, int32_t frame_index, const char* label);
SC_API int32_t sc_clip_set_fps(ScHandle* handle, int32_t clip_index, int32_t fps);
SC_API int32_t sc_frame_add(ScHandle* handle, int32_t clip_index);
SC_API int32_t sc_frame_duplicate(ScHandle* handle, int32_t clip_index, int32_t frame_index);
SC_API int32_t sc_frame_delete(ScHandle* handle, int32_t clip_index, int32_t frame_index);
SC_API int32_t sc_layer_get_matrix(ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t layer_index, float* values6);
SC_API int32_t sc_layer_set_matrix(ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t layer_index, const float* values6);
SC_API int32_t sc_layer_get_alpha(ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t layer_index, float* alpha_percent);
SC_API int32_t sc_layer_set_alpha(ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t layer_index, float alpha_percent);

SC_API int32_t sc_render_start(ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t max_dimension, const char** error);

SC_API int32_t sc_render_start_excluding_layer(ScHandle* handle, int32_t clip_index, int32_t frame_index,
                                               int32_t excluded_layer_index, int32_t max_dimension,
                                               const char** error);
SC_API int32_t sc_render_start_only_layer(ScHandle* handle, int32_t clip_index, int32_t frame_index,
                                          int32_t only_layer_index, int32_t max_dimension,
                                          const char** error);
SC_API int32_t sc_render_status(ScHandle* handle, int32_t task_id);
SC_API int32_t sc_render_finish(ScHandle* handle, int32_t task_id, uint8_t** pixels, int32_t* width, int32_t* height, float* scale, float* origin_x, float* origin_y, int32_t* diagnostics8, const char** error);
SC_API void sc_render_release(ScHandle* handle, int32_t task_id);

SC_API void sc_render_scene_cache_clear(ScHandle* handle);

SC_API int32_t sc_stage_set_viewport_aspect(ScHandle* handle, float aspect);

SC_API int32_t sc_stage_get_bounds(ScHandle* handle, int32_t clip_index, float* bounds4);

SC_API int32_t sc_render_text_field_count(ScHandle* handle, int32_t clip_index, int32_t frame_index);
SC_API int32_t sc_render_text_fields_copy(ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t capacity, int32_t* ids, float* matrices15);

SC_API int32_t sc_render_mask_count(ScHandle* handle, int32_t clip_index, int32_t frame_index);
SC_API int32_t sc_render_mask_triangle_count(ScHandle* handle, int32_t clip_index, int32_t frame_index);
SC_API int32_t sc_render_mask_triangles_copy(ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t capacity, float* triangles7);
SC_API int32_t sc_text_field_get_info(ScHandle* handle, int32_t symbol_id, float* bounds4, int32_t* attributes5, uint32_t* colors2, float* bend_angle);
SC_API int32_t sc_text_field_get_string(ScHandle* handle, int32_t symbol_id, int32_t which, char* output, int32_t capacity);

SC_API uint8_t* sc_render_frame_rgba(
    ScHandle* handle,
    int32_t clip_index,
    int32_t frame_index,
    int32_t max_dimension,
    int32_t* width,
    int32_t* height,
    float* pixels_per_scene_unit,
    float* scene_origin_x,
    float* scene_origin_y,
    int32_t* diagnostics8);
SC_API uint8_t* sc_render_frame_rgba_excluding_layer(
    ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t excluded_layer_index,
    int32_t max_dimension, int32_t* width, int32_t* height, float* pixels_per_scene_unit,
    float* scene_origin_x, float* scene_origin_y, int32_t* diagnostics8);
SC_API uint8_t* sc_render_frame_rgba_only_layer(
    ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t only_layer_index,
    int32_t max_dimension, int32_t* width, int32_t* height, float* pixels_per_scene_unit,
    float* scene_origin_x, float* scene_origin_y, int32_t* diagnostics8);

SC_API int32_t sc_pick_layer(ScHandle* handle, int32_t clip_index, int32_t frame_index, float scene_x, float scene_y);

SC_API int32_t sc_layer_bounds(ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t layer_index, float* bounds4);
SC_API int32_t sc_layer_frame_bounds(ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t layer_index, float* bounds4);
SC_API void sc_free(void* ptr);
SC_API int32_t sc_create_movieclip(ScHandle* handle, const char* name);
SC_API int32_t sc_create_text_field(ScHandle* handle, int32_t clip_index, int32_t frame_index, const char* name);
SC_API int32_t sc_text_field_set_info(ScHandle* handle, int32_t symbol_id, const float* bounds4, const int32_t* attributes5, const uint32_t* colors2, float bend_angle);
SC_API int32_t sc_text_field_set_string(ScHandle* handle, int32_t symbol_id, int32_t which, const char* value);
SC_API int32_t sc_create_movieclip_modifier(ScHandle* handle, int32_t clip_index, int32_t frame_index, int32_t modifier_type, const char* name);
SC_API int32_t sc_movieclip_modifier_set_type(ScHandle* handle, int32_t symbol_id, int32_t modifier_type);
SC_API int32_t sc_import_bitmap(ScHandle* handle, int32_t clip_index, int32_t frame_index, const uint8_t* rgba, int32_t width, int32_t height, const char* name, int32_t replace_layer_index);
SC_API int32_t sc_create_vector_shape(ScHandle* handle, int32_t clip_index, int32_t frame_index, const float* triangle_xy, int32_t vertex_count, const uint8_t* rgba, const char* name, int32_t replace_layer_index);
SC_API int32_t sc_update_vector_shape(ScHandle* handle, int32_t symbol_id, const float* triangle_xy, int32_t vertex_count, const uint8_t* rgba);

#ifdef __cplusplus
}
#endif

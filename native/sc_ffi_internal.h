#pragma once

#include "sc_ffi.h"
#include "flash/objects/SupercellSWF.h"
#include "core/image/raw_image.h"

#include <array>
#include <atomic>
#include <cstddef>
#include <cstdint>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <unordered_map>
#include <unordered_set>
#include <vector>

inline void configure_import_texture_compression() {
    static std::once_flag configured;
    std::call_once(configured, [] {
        sc::flash::SWFTexture::KhronosCompressionFormat =
            sc::texture::glInternalFormat::COMPRESSED_RGBA_ASTC_4x4;
    });
}

struct SpriteMeta {
    std::string name;
    uint32_t texture_index = 0;
    uint16_t x = 0;
    uint16_t y = 0;
    uint16_t width = 0;
    uint16_t height = 0;
};

struct HiddenFrameElement {
    sc::flash::MovieClipFrameElement element;
    size_t display_position = 0;
};

struct SceneBounds {
    float min_x = 0.f;
    float min_y = 0.f;
    float max_x = 0.f;
    float max_y = 0.f;
    bool valid = false;
};

struct ScSaveTask {
    int32_t id = 0;
    std::atomic<int32_t> status{0};
    std::string error;
    std::thread worker;
};

struct ScRenderTask {
    int32_t id = 0;
    std::atomic<int32_t> status{0};
    std::string error;
    uint8_t* pixels = nullptr;
    int32_t width = 0;
    int32_t height = 0;
    float scale = 1.f;
    float origin_x = 0.f;
    float origin_y = 0.f;
    std::array<int32_t, 8> diagnostics{};
    std::thread worker;
};

struct ScHandle {
    sc::flash::SupercellSWF swf;
    std::vector<std::shared_ptr<ScSaveTask>> save_tasks;
    std::vector<std::shared_ptr<ScRenderTask>> render_tasks;
    int32_t next_save_task_id = 1;
    int32_t next_render_task_id = 1;
    std::vector<SpriteMeta> sprites;
    std::unordered_map<uint16_t, size_t> shape_indices;
    std::unordered_map<uint16_t, size_t> movieclip_indices;
    std::unordered_map<uint16_t, size_t> textfield_indices;
    std::vector<wk::RawImageRef> textures;
    std::vector<uint8_t> texture_cache_state;

    std::mutex texture_cache_mutex;
    std::unordered_map<uint64_t, HiddenFrameElement> hidden_frame_elements;
    std::unordered_map<int32_t, SceneBounds> stage_bounds;

    float stage_viewport_aspect = 0.f;
    std::unordered_set<uint64_t> owned_matrix_keys;
    std::mutex render_scene_cache_mutex;
    std::unordered_map<uint64_t, std::shared_ptr<void>> render_scene_cache;
    std::unordered_map<uint64_t, size_t> render_scene_cache_sizes;
    size_t render_scene_cache_bytes = 0;
    uint64_t render_scene_cache_clock = 0;
    uint64_t render_scene_cache_generation = 0;
    bool is_sc2 = false;
    bool save_lowres_textures = false;

    int32_t save_compression = 0;
};

struct ScOpenTask {
    std::atomic<int32_t> status{0};
    std::string error;
    std::unique_ptr<ScHandle> document;
    std::thread worker;
};

namespace scffi {
inline constexpr int kMaxMovieClipNestingDepth = 64;

extern thread_local std::string g_last_error;
extern thread_local std::string g_return_string;
extern std::mutex g_open_tasks_mutex;
extern std::mutex g_open_load_mutex;
extern std::unordered_map<int32_t, std::shared_ptr<ScOpenTask>> g_open_tasks;
extern std::atomic<int32_t> g_next_open_task_id;

sc::flash::SWFString make_limited_swf_string(const char* value);
std::string unique_export_name(sc::flash::SupercellSWF& swf, const std::string& requested);
uint16_t next_display_object_id(const sc::flash::SupercellSWF& swf);
uint64_t hidden_element_key(int32_t clip_index, int32_t frame_index, int32_t layer_index);
uint64_t owned_matrix_key(uint32_t bank_index, uint16_t matrix_index);
void shift_hidden_frames(ScHandle* handle, int32_t clip_index, int32_t frame_index, bool duplicate);

void cache_textures(ScHandle* handle);
wk::RawImageRef ensure_texture_cache(ScHandle* handle, uint32_t texture_index);
void build_sprites(ScHandle* handle);

sc::flash::MovieClip* get_clip(ScHandle* handle, int32_t index);
void rebuild_symbol_indices(ScHandle* handle);

sc::flash::Shape* get_shape_by_id(ScHandle* handle, uint16_t id);
sc::flash::MovieClip* get_clip_by_id(ScHandle* handle, uint16_t id);
sc::flash::TextField* get_text_field_by_id(ScHandle* handle, uint16_t id);
sc::flash::MovieClipModifier* get_modifier_by_id(ScHandle* handle, uint16_t id);
std::string export_name(ScHandle* handle, uint16_t id, const char* fallback_prefix);
using ExportNameIndex = std::unordered_map<uint16_t, std::string>;
ExportNameIndex build_export_name_index(const sc::flash::SupercellSWF& swf);
std::string indexed_export_name(const ExportNameIndex& index, uint16_t id, const char* prefix);
void write_name_slot(uint8_t* output, size_t stride, const std::string& name);

void invalidate_frame_range_cache();
bool frame_range(const sc::flash::MovieClip& clip, int32_t frame_index, size_t& offset, size_t& count);
sc::flash::MovieClipFrameElement* frame_layer_element(sc::flash::MovieClip& clip, int32_t frame_index, int32_t layer_index);
sc::flash::Matrix2D identity_matrix();
sc::flash::Matrix2D layer_matrix(ScHandle* handle, sc::flash::MovieClip& clip, const sc::flash::MovieClipFrameElement& element);
const char* safe_name(const std::string& value);

void compact_unreferenced_textures(ScHandle* handle);
uint32_t append_solid_texture(ScHandle* handle, const uint8_t* rgba);
float sc1_twip_coordinate(float value);
float vector_shape_coordinate(float value, bool is_sc2);
void write_vector_mesh(sc::flash::Shape& shape, uint32_t texture_index, const float* triangle_xy, int32_t vertex_count, bool is_sc2);
bool valid_vector_mesh(const float* triangle_xy, int32_t vertex_count, const uint8_t* rgba, bool is_sc2);

std::unique_ptr<ScHandle> load_sc_document(const std::string& path);
void warmup_document_first_clip(ScHandle* handle);
void clear_cached_render_scenes(ScHandle* handle);
}

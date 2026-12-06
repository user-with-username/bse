#pragma once

#include "sc_ffi_internal.h"

#include <array>
#include <limits>
#include <memory>
#include <vector>

namespace scffi::render {

using Matrix2D = sc::flash::Matrix2D;
using sc::flash::ColorTransform;
using sc::flash::MovieClip;
using sc::flash::Shape;
using sc::flash::ShapeDrawBitmapCommand;
using sc::flash::ShapeDrawBitmapCommandVertex;
using sc::flash::TextField;
struct RenderVertex {
    float x = 0.f, y = 0.f, u = 0.f, v = 0.f;
};
struct RenderTriangle {
    std::array<RenderVertex, 3> p;
    wk::RawImageRef image;
    float mr = 1.f, mg = 1.f, mb = 1.f;
    float ar = 0.f, ag = 0.f, ab = 0.f;
    float alpha = 1.f;
    int32_t mask_index = -1;
};
struct RenderMask {
    std::vector<RenderTriangle> triangles;
    int32_t parent_mask = -1;
};
struct RenderSceneCacheEntry {
    std::vector<RenderTriangle> triangles;
    std::vector<RenderMask> masks;
    float min_x = std::numeric_limits<float>::max();
    float min_y = std::numeric_limits<float>::max();
    float max_x = std::numeric_limits<float>::lowest();
    float max_y = std::numeric_limits<float>::lowest();
    std::array<int32_t, 8> diagnostics{};
    size_t byte_size = 0;
    uint64_t last_used = 0;
};
struct Renderer {
    ScHandle* handle;
    std::vector<RenderTriangle> triangles;
    std::vector<RenderMask> masks;
    std::shared_ptr<RenderSceneCacheEntry> cached_scene;
    const std::vector<RenderTriangle>& resolved_triangles() const;
    const std::vector<RenderMask>& resolved_masks() const;
    float min_x = std::numeric_limits<float>::max();
    float min_y = std::numeric_limits<float>::max();
    float max_x = std::numeric_limits<float>::lowest();
    float max_y = std::numeric_limits<float>::lowest();
    int32_t diagnostics[8] = {0, 0, 0, 0, 0, 0, 0, 0};
};

uint64_t render_scene_cache_key(int32_t clip_index, int32_t frame_index);
bool restore_cached_render_scene(ScHandle*, int32_t, int32_t, Renderer&);
void store_cached_render_scene(ScHandle*, int32_t, int32_t, const Renderer&, uint64_t);
void clear_cached_render_scenes(ScHandle*);
Matrix2D multiply_matrix(const Matrix2D&, const Matrix2D&);
RenderVertex transform_vertex(const ShapeDrawBitmapCommandVertex&, const Matrix2D&);
void include_bounds(Renderer&, const RenderVertex&);
bool add_triangle(Renderer&, const ShapeDrawBitmapCommand&, const std::array<size_t, 3>&, const Matrix2D&, const ColorTransform*, int32_t active_mask = -1, int32_t target_mask = -1);

void collect_clip(Renderer&, MovieClip&, int32_t, const Matrix2D&, const ColorTransform*, int,
                  int32_t inherited_mask = -1, int32_t target_mask = -1,
                  int32_t root_layer_filter_mode = 0, int32_t root_layer_filter_index = -1);
void collect_movieclip_bounds(ScHandle*, MovieClip&, int32_t, const Matrix2D&, SceneBounds&, int);
void collect_movieclip_bounds_all_frames(ScHandle*, MovieClip&, const Matrix2D&, SceneBounds&, int);
SceneBounds calculate_stage_bounds(ScHandle*, MovieClip&, int32_t preferred_frame = -1);
void center_layer_on_stage(ScHandle*, int32_t, int32_t, int32_t);
void constrain_layer_matrix_to_stage(ScHandle*, int32_t, int32_t, int32_t, Matrix2D&);
uint8_t channel(float);
void raster_triangle(uint8_t*, int, int, float, float, float, const RenderTriangle&, const std::vector<uint8_t>* mask_alpha = nullptr);
void raster_triangle_alpha(uint8_t*, int, int, float, float, float, const RenderTriangle&, const std::vector<uint8_t>* parent_mask = nullptr);
bool point_in_triangle(float, float, const RenderVertex&, const RenderVertex&, const RenderVertex&);
bool shape_hit_test(ScHandle*, const Shape&, const Matrix2D&, float, float);
bool text_field_hit_test(const TextField&, const Matrix2D&, float, float);
bool clip_hit_test(ScHandle*, MovieClip&, int32_t, const Matrix2D&, float, float, int);
void collect_symbol_bounds(ScHandle*, uint16_t, int32_t, const Matrix2D&, SceneBounds&, int);
}

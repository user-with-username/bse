#include "sc_ffi_render_internal.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstring>
#include <limits>
#include <memory>
#include <mutex>
#include <utility>

#include "core/math/color_rgba.h"

using namespace sc::flash;
using namespace scffi;
using namespace scffi::render;

namespace scffi::render {
namespace {

wk::RawImageRef cached_texture_for_hit_test(ScHandle* handle, uint32_t texture_index) {
    if (!handle) return nullptr;
    std::unique_lock<std::mutex> lock(handle->texture_cache_mutex, std::try_to_lock);
    if (!lock.owns_lock() || texture_index >= handle->textures.size() ||
        texture_index >= handle->texture_cache_state.size() ||
        handle->texture_cache_state[texture_index] != 2) return nullptr;
    return handle->textures[texture_index];
}
}

bool point_in_triangle(float px, float py, const RenderVertex& a, const RenderVertex& b, const RenderVertex& c) {
    const float d = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y);
    if (!std::isfinite(d) || std::fabs(d) < 0.00001f) return false;
    const float u = ((b.y - c.y) * (px - c.x) + (c.x - b.x) * (py - c.y)) / d;
    const float v = ((c.y - a.y) * (px - c.x) + (a.x - c.x) * (py - c.y)) / d;
    const float w = 1.f - u - v;
    return u >= -0.001f && v >= -0.001f && w >= -0.001f;
}

bool shape_hit_test(ScHandle* handle, const Shape& shape, const Matrix2D& matrix, float x, float y) {
    if (!handle) return false;
    for (const ShapeDrawBitmapCommand& command : shape.commands) {
        const size_t n = command.vertices.size();
        if (n < 3) continue;

        const wk::RawImageRef texture = cached_texture_for_hit_test(handle, command.texture_index);
        const bool hasAlphaTexture = texture && texture->depth() == wk::Image::PixelDepth::RGBA8 &&
            texture->width() > 0 && texture->height() > 0;

        auto test = [&](size_t i0, size_t i1, size_t i2) {
            if (i0 >= n || i1 >= n || i2 >= n) return false;
            const RenderVertex a = transform_vertex(command.vertices[i0], matrix);
            const RenderVertex b = transform_vertex(command.vertices[i1], matrix);
            const RenderVertex c = transform_vertex(command.vertices[i2], matrix);
            if (!point_in_triangle(x, y, a, b, c)) return false;

            const float determinant = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y);
            if (!std::isfinite(determinant) || std::fabs(determinant) < 0.00001f) return false;
            const float wa = ((b.y - c.y) * (x - c.x) + (c.x - b.x) * (y - c.y)) / determinant;
            const float wb = ((c.y - a.y) * (x - c.x) + (a.x - c.x) * (y - c.y)) / determinant;
            const float wc = 1.f - wa - wb;
            if (!std::isfinite(wa) || !std::isfinite(wb) || !std::isfinite(wc)) return false;

            if (!hasAlphaTexture) return false;
            const float u = wa * a.u + wb * b.u + wc * c.u;
            const float v = wa * a.v + wb * b.v + wc * c.v;
            if (!std::isfinite(u) || !std::isfinite(v)) return false;

            const float px = std::clamp(u, 0.f, 1.f) * static_cast<float>(texture->width() - 1);
            const float py = std::clamp(v, 0.f, 1.f) * static_cast<float>(texture->height() - 1);
            const int x0 = std::clamp(static_cast<int>(std::floor(px)), 0, static_cast<int>(texture->width()) - 1);
            const int y0 = std::clamp(static_cast<int>(std::floor(py)), 0, static_cast<int>(texture->height()) - 1);
            const int x1 = std::min(x0 + 1, static_cast<int>(texture->width()) - 1);
            const int y1 = std::min(y0 + 1, static_cast<int>(texture->height()) - 1);
            const float fx = px - static_cast<float>(x0);
            const float fy = py - static_cast<float>(y0);
            const float a00 = texture->at<wk::ColorRGBA>(static_cast<uint16_t>(x0), static_cast<uint16_t>(y0)).a;
            const float a10 = texture->at<wk::ColorRGBA>(static_cast<uint16_t>(x1), static_cast<uint16_t>(y0)).a;
            const float a01 = texture->at<wk::ColorRGBA>(static_cast<uint16_t>(x0), static_cast<uint16_t>(y1)).a;
            const float a11 = texture->at<wk::ColorRGBA>(static_cast<uint16_t>(x1), static_cast<uint16_t>(y1)).a;
            const float top = a00 + (a10 - a00) * fx;
            const float bottom = a01 + (a11 - a01) * fx;
            const float alpha = top + (bottom - top) * fy;

            return alpha >= 8.f;
        };

        if (command.type == TriangulatorFunction::Fan) {
            for (size_t i = 1; i + 1 < n; ++i) if (test(0, i, i + 1)) return true;
        } else {
            for (size_t i = 0; i + 2 < n; ++i) {
                if ((i & 1) == 0) { if (test(i, i + 1, i + 2)) return true; }
                else { if (test(i + 1, i, i + 2)) return true; }
            }
        }
    }
    return false;
}

bool text_field_hit_test(const TextField& field, const Matrix2D& matrix, float x, float y) {
    const float determinant = matrix.a * matrix.d - matrix.b * matrix.c;
    if (!std::isfinite(determinant) || std::fabs(determinant) < 0.00001f) return false;
    const float dx = x - matrix.tx;
    const float dy = y - matrix.ty;
    const float local_x = (matrix.d * dx - matrix.c * dy) / determinant;
    const float local_y = (-matrix.b * dx + matrix.a * dy) / determinant;

    constexpr float twip_to_scene = 0.05f;
    const float left = static_cast<float>(std::min(field.left, field.right)) * twip_to_scene;
    const float right = static_cast<float>(std::max(field.left, field.right)) * twip_to_scene;
    const float top = static_cast<float>(std::min(field.top, field.bottom)) * twip_to_scene;
    const float bottom = static_cast<float>(std::max(field.top, field.bottom)) * twip_to_scene;
    return right > left && bottom > top && local_x >= left && local_x <= right && local_y >= top && local_y <= bottom;
}

bool clip_hit_test(ScHandle* handle, MovieClip& clip, int32_t frame_index, const Matrix2D& parent,
                   float x, float y, int depth) {
    if (depth > kMaxMovieClipNestingDepth || clip.frames.empty()) return false;
    const int32_t frame = (frame_index % static_cast<int32_t>(clip.frames.size()) + static_cast<int32_t>(clip.frames.size())) % static_cast<int32_t>(clip.frames.size());
    size_t offset = 0, count = 0;
    if (!frame_range(clip, frame, offset, count)) return false;
    MatrixBank* bank = clip.bank_index < handle->swf.matrixBanks.size() ? &handle->swf.matrixBanks[clip.bank_index] : nullptr;
    for (size_t reverse = count; reverse > 0; --reverse) {
        const MovieClipFrameElement& element = clip.frame_elements[offset + reverse - 1];
        if (element.instance_index >= clip.childrens.size()) continue;
        const auto& instance = clip.childrens[element.instance_index];
        Matrix2D local = identity_matrix();
        if (bank && element.matrix_index != 0xFFFF && element.matrix_index < bank->matrices.size()) local = bank->matrices[element.matrix_index];
        const Matrix2D combined = multiply_matrix(parent, local);
        if (Shape* shape = get_shape_by_id(handle, instance.id)) {
            if (shape_hit_test(handle, *shape, combined, x, y)) return true;
        } else if (TextField* field = get_text_field_by_id(handle, instance.id)) {
            if (text_field_hit_test(*field, combined, x, y)) return true;
        } else if (MovieClip* nested = get_clip_by_id(handle, instance.id)) {
            const int parent_rate = std::max<int>(1, clip.frame_rate);
            const int nested_frame = static_cast<int>(std::floor(frame * nested->frame_rate / static_cast<float>(parent_rate)));
            if (clip_hit_test(handle, *nested, nested_frame, combined, x, y, depth + 1)) return true;
        }
    }
    return false;
}

}

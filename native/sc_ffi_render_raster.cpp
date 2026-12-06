#include "sc_ffi_render_internal.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstring>
#include <limits>
#include <memory>
#include <mutex>
#include <utility>

using namespace sc::flash;
using namespace scffi;
using namespace scffi::render;

namespace scffi::render {
namespace {
void sample_texture_bilinear(const wk::RawImage& image, float u, float v,
                              float& red, float& green, float& blue, float& alpha) {
    const int width = static_cast<int>(image.width());
    const int height = static_cast<int>(image.height());
    if (width <= 0 || height <= 0) {
        red = green = blue = alpha = 0.f;
        return;
    }

    const float x = std::clamp(u, 0.f, 1.f) * static_cast<float>(width - 1);
    const float y = std::clamp(v, 0.f, 1.f) * static_cast<float>(height - 1);
    const int x0 = static_cast<int>(std::floor(x));
    const int y0 = static_cast<int>(std::floor(y));
    const int x1 = std::min(x0 + 1, width - 1);
    const int y1 = std::min(y0 + 1, height - 1);
    const float fx = x - static_cast<float>(x0);
    const float fy = y - static_cast<float>(y0);

    const auto& c00 = image.at<wk::ColorRGBA>(static_cast<uint16_t>(x0), static_cast<uint16_t>(y0));
    const auto& c10 = image.at<wk::ColorRGBA>(static_cast<uint16_t>(x1), static_cast<uint16_t>(y0));
    const auto& c01 = image.at<wk::ColorRGBA>(static_cast<uint16_t>(x0), static_cast<uint16_t>(y1));
    const auto& c11 = image.at<wk::ColorRGBA>(static_cast<uint16_t>(x1), static_cast<uint16_t>(y1));
    const auto lerp = [](float a, float b, float t) { return a + (b - a) * t; };
    const auto bilinear = [&](float top_left, float top_right,
                              float bottom_left, float bottom_right) {
        const float top = lerp(top_left, top_right, fx);
        const float bottom = lerp(bottom_left, bottom_right, fx);
        return lerp(top, bottom, fy);
    };
    alpha = bilinear(c00.a, c10.a, c01.a, c11.a);

    const auto premultiplied = [](uint8_t color, uint8_t a) {
        return static_cast<float>(color) * (static_cast<float>(a) / 255.f);
    };
    const float premultiplied_red = bilinear(
        premultiplied(c00.r, c00.a), premultiplied(c10.r, c10.a),
        premultiplied(c01.r, c01.a), premultiplied(c11.r, c11.a));
    const float premultiplied_green = bilinear(
        premultiplied(c00.g, c00.a), premultiplied(c10.g, c10.a),
        premultiplied(c01.g, c01.a), premultiplied(c11.g, c11.a));
    const float premultiplied_blue = bilinear(
        premultiplied(c00.b, c00.a), premultiplied(c10.b, c10.a),
        premultiplied(c01.b, c01.a), premultiplied(c11.b, c11.a));
    if (alpha > 0.f) {
        const float inverse_alpha = 255.f / alpha;
        red = premultiplied_red * inverse_alpha;
        green = premultiplied_green * inverse_alpha;
        blue = premultiplied_blue * inverse_alpha;
    } else {
        red = green = blue = 0.f;
    }
}

float sample_texture_alpha_bilinear(const wk::RawImage& image, float u, float v) {
    const int width = static_cast<int>(image.width());
    const int height = static_cast<int>(image.height());
    if (width <= 0 || height <= 0) return 0.f;
    const float x = std::clamp(u, 0.f, 1.f) * static_cast<float>(width - 1);
    const float y = std::clamp(v, 0.f, 1.f) * static_cast<float>(height - 1);
    const int x0 = static_cast<int>(std::floor(x));
    const int y0 = static_cast<int>(std::floor(y));
    const int x1 = std::min(x0 + 1, width - 1);
    const int y1 = std::min(y0 + 1, height - 1);
    const float fx = x - static_cast<float>(x0);
    const float fy = y - static_cast<float>(y0);
    const float topLeft = image.at<wk::ColorRGBA>(static_cast<uint16_t>(x0), static_cast<uint16_t>(y0)).a;
    const float topRight = image.at<wk::ColorRGBA>(static_cast<uint16_t>(x1), static_cast<uint16_t>(y0)).a;
    const float bottomLeft = image.at<wk::ColorRGBA>(static_cast<uint16_t>(x0), static_cast<uint16_t>(y1)).a;
    const float bottomRight = image.at<wk::ColorRGBA>(static_cast<uint16_t>(x1), static_cast<uint16_t>(y1)).a;
    const float top = topLeft + (topRight - topLeft) * fx;
    const float bottom = bottomLeft + (bottomRight - bottomLeft) * fx;
    return top + (bottom - top) * fy;
}
}

uint8_t channel(float value) {
    return static_cast<uint8_t>(std::clamp(value, 0.f, 255.f));
}

void raster_triangle(uint8_t* output, int width, int height, float scale, float min_x, float min_y,
                     const RenderTriangle& tri, const std::vector<uint8_t>* mask_alpha) {
    if (!tri.image || tri.image->depth() != wk::Image::PixelDepth::RGBA8) return;
    const float x[3] = {(tri.p[0].x - min_x) * scale, (tri.p[1].x - min_x) * scale, (tri.p[2].x - min_x) * scale};
    const float y[3] = {(tri.p[0].y - min_y) * scale, (tri.p[1].y - min_y) * scale, (tri.p[2].y - min_y) * scale};
    const float denom = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2]);
    if (std::fabs(denom) < 0.00001f) return;
    const int min_px = std::clamp(static_cast<int>(std::floor(std::min({x[0], x[1], x[2]}))), 0, width - 1);
    const int max_px = std::clamp(static_cast<int>(std::ceil(std::max({x[0], x[1], x[2]}))), 0, width - 1);
    const int min_py = std::clamp(static_cast<int>(std::floor(std::min({y[0], y[1], y[2]}))), 0, height - 1);
    const int max_py = std::clamp(static_cast<int>(std::ceil(std::max({y[0], y[1], y[2]}))), 0, height - 1);

    for (int py = min_py; py <= max_py; py++) {
        for (int px = min_px; px <= max_px; px++) {
            const float fx = px + 0.5f, fy = py + 0.5f;
            const float w0 = ((y[1] - y[2]) * (fx - x[2]) + (x[2] - x[1]) * (fy - y[2])) / denom;
            const float w1 = ((y[2] - y[0]) * (fx - x[2]) + (x[0] - x[2]) * (fy - y[2])) / denom;
            const float w2 = 1.f - w0 - w1;
            if (w0 < -0.001f || w1 < -0.001f || w2 < -0.001f) continue;
            const float u = w0 * tri.p[0].u + w1 * tri.p[1].u + w2 * tri.p[2].u;
            const float v = w0 * tri.p[0].v + w1 * tri.p[1].v + w2 * tri.p[2].v;
            if (!std::isfinite(u) || !std::isfinite(v)) continue;
            float sampled_r = 0.f, sampled_g = 0.f, sampled_b = 0.f, sampled_a = 0.f;
            sample_texture_bilinear(*tri.image, u, v, sampled_r, sampled_g, sampled_b, sampled_a);
            const size_t pixel_index = static_cast<size_t>(py) * width + px;
            float sa = (sampled_a / 255.f) * tri.alpha;
            if (mask_alpha && pixel_index < mask_alpha->size()) sa *= (*mask_alpha)[pixel_index] / 255.f;
            if (sa <= 0.f) continue;
            const float sr = std::clamp(sampled_r * tri.mr + tri.ar, 0.f, 255.f);
            const float sg = std::clamp(sampled_g * tri.mg + tri.ag, 0.f, 255.f);
            const float sb = std::clamp(sampled_b * tri.mb + tri.ab, 0.f, 255.f);
            uint8_t* dst = output + (static_cast<size_t>(py) * width + px) * 4;
            const float da = dst[3] / 255.f;
            const float oa = sa + da * (1.f - sa);
            if (oa <= 0.f) continue;
            dst[0] = channel((sr * sa + dst[0] * da * (1.f - sa)) / oa);
            dst[1] = channel((sg * sa + dst[1] * da * (1.f - sa)) / oa);
            dst[2] = channel((sb * sa + dst[2] * da * (1.f - sa)) / oa);
            dst[3] = channel(oa * 255.f);
        }
    }
}

void raster_triangle_alpha(uint8_t* output, int width, int height, float scale, float min_x, float min_y,
                           const RenderTriangle& tri, const std::vector<uint8_t>* parent_mask) {
    if (!tri.image || tri.image->depth() != wk::Image::PixelDepth::RGBA8) return;
    const float x[3] = {(tri.p[0].x - min_x) * scale, (tri.p[1].x - min_x) * scale, (tri.p[2].x - min_x) * scale};
    const float y[3] = {(tri.p[0].y - min_y) * scale, (tri.p[1].y - min_y) * scale, (tri.p[2].y - min_y) * scale};
    const float denom = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2]);
    if (std::fabs(denom) < 0.00001f) return;
    const int min_px = std::clamp(static_cast<int>(std::floor(std::min({x[0], x[1], x[2]}))), 0, width - 1);
    const int max_px = std::clamp(static_cast<int>(std::ceil(std::max({x[0], x[1], x[2]}))), 0, width - 1);
    const int min_py = std::clamp(static_cast<int>(std::floor(std::min({y[0], y[1], y[2]}))), 0, height - 1);
    const int max_py = std::clamp(static_cast<int>(std::ceil(std::max({y[0], y[1], y[2]}))), 0, height - 1);
    for (int py = min_py; py <= max_py; py++) {
        for (int px = min_px; px <= max_px; px++) {
            const float fx = px + 0.5f, fy = py + 0.5f;
            const float w0 = ((y[1] - y[2]) * (fx - x[2]) + (x[2] - x[1]) * (fy - y[2])) / denom;
            const float w1 = ((y[2] - y[0]) * (fx - x[2]) + (x[0] - x[2]) * (fy - y[2])) / denom;
            const float w2 = 1.f - w0 - w1;
            if (w0 < -0.001f || w1 < -0.001f || w2 < -0.001f) continue;
            const float u = w0 * tri.p[0].u + w1 * tri.p[1].u + w2 * tri.p[2].u;
            const float v = w0 * tri.p[0].v + w1 * tri.p[1].v + w2 * tri.p[2].v;
            if (!std::isfinite(u) || !std::isfinite(v)) continue;
            const float sampled_a = sample_texture_alpha_bilinear(*tri.image, u, v);
            const size_t pixel_index = static_cast<size_t>(py) * width + px;
            float alpha = (sampled_a / 255.f) * tri.alpha;
            if (parent_mask && pixel_index < parent_mask->size()) alpha *= (*parent_mask)[pixel_index] / 255.f;
            if (alpha <= 0.f) continue;
            const float old_alpha = output[pixel_index] / 255.f;
            output[pixel_index] = channel((alpha + old_alpha * (1.f - alpha)) * 255.f);
        }
    }
}

}

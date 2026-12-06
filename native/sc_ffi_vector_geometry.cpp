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

namespace scffi {
float sc1_twip_coordinate(float value) {

    const float twips = std::round(value / 0.05f);
    float snapped = twips * 0.05f;
    if (snapped > 0.f) snapped = std::nextafter(snapped, std::numeric_limits<float>::infinity());
    else if (snapped < 0.f) snapped = std::nextafter(snapped, -std::numeric_limits<float>::infinity());
    return snapped;
}

float vector_shape_coordinate(float value, bool is_sc2) {
    return is_sc2 ? value : sc1_twip_coordinate(value);
}

void write_vector_mesh(Shape& shape, uint32_t texture_index, const float* triangle_xy,
                       int32_t vertex_count, bool is_sc2) {
    shape.commands.clear();
    shape.commands.reserve(static_cast<size_t>(vertex_count / 3));
    for (int32_t i = 0; i < vertex_count; i += 3) {

        const int32_t first = i * 2;
        const int32_t second = (i + 1) * 2;
        const int32_t third = (i + 2) * 2;
        const float ax = vector_shape_coordinate(triangle_xy[first], is_sc2);
        const float ay = vector_shape_coordinate(triangle_xy[first + 1], is_sc2);
        float bx = vector_shape_coordinate(triangle_xy[second], is_sc2);
        float by = vector_shape_coordinate(triangle_xy[second + 1], is_sc2);
        float cx = vector_shape_coordinate(triangle_xy[third], is_sc2);
        float cy = vector_shape_coordinate(triangle_xy[third + 1], is_sc2);

        const float twice_area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
        if (twice_area < 0.f) {
            std::swap(bx, cx);
            std::swap(by, cy);
        }

        ShapeDrawBitmapCommand& command = shape.commands.emplace_back();
        command.texture_index = texture_index;
        command.type = is_sc2 ? TriangulatorFunction::Strip : TriangulatorFunction::Fan;
        command.vertices.reserve(4);
        command.vertices.emplace_back(ShapeDrawBitmapCommandVertex{ax, ay, 0.5f, 0.5f});
        command.vertices.emplace_back(ShapeDrawBitmapCommandVertex{bx, by, 0.5f, 0.5f});
        command.vertices.emplace_back(ShapeDrawBitmapCommandVertex{cx, cy, 0.5f, 0.5f});
        command.vertices.emplace_back(ShapeDrawBitmapCommandVertex{cx, cy, 0.5f, 0.5f});

        if (is_sc2) command.sort_advanced_vertices(true);
    }
}

bool valid_vector_mesh(const float* triangle_xy, int32_t vertex_count, const uint8_t* rgba, bool is_sc2) {
    if (!triangle_xy || !rgba || vertex_count < 3 || vertex_count % 3 != 0 || vertex_count > 49149) return false;
    for (int32_t i = 0; i < vertex_count * 2; ++i) {
        if (!std::isfinite(triangle_xy[i]) || std::fabs(triangle_xy[i]) > 100000.f) return false;
    }
    for (int32_t i = 0; i < vertex_count; i += 3) {
        const int32_t first = i * 2;
        const int32_t second = (i + 1) * 2;
        const int32_t third = (i + 2) * 2;
        const float ax = vector_shape_coordinate(triangle_xy[first], is_sc2);
        const float ay = vector_shape_coordinate(triangle_xy[first + 1], is_sc2);
        const float bx = vector_shape_coordinate(triangle_xy[second], is_sc2);
        const float by = vector_shape_coordinate(triangle_xy[second + 1], is_sc2);
        const float cx = vector_shape_coordinate(triangle_xy[third], is_sc2);
        const float cy = vector_shape_coordinate(triangle_xy[third + 1], is_sc2);
        const float twice_area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);

        if (!std::isfinite(twice_area) || std::fabs(twice_area) < 0.0001f) return false;
    }
    return true;
}
}

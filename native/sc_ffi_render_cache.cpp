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
const std::vector<RenderTriangle>& Renderer::resolved_triangles() const {
    return cached_scene ? cached_scene->triangles : triangles;
}

const std::vector<RenderMask>& Renderer::resolved_masks() const {
    return cached_scene ? cached_scene->masks : masks;
}

constexpr size_t kRenderSceneCacheLimitBytes = 48u * 1024u * 1024u;
constexpr size_t kRenderSceneCacheLimitEntries = 192u;

uint64_t render_scene_cache_key(int32_t clip_index, int32_t frame_index) {
    return (static_cast<uint64_t>(static_cast<uint32_t>(clip_index)) << 32) |
           static_cast<uint32_t>(frame_index);
}

bool restore_cached_render_scene(ScHandle* handle, int32_t clip_index, int32_t frame_index, Renderer& renderer) {
    if (!handle || clip_index < 0 || frame_index < 0) return false;
    const uint64_t key = render_scene_cache_key(clip_index, frame_index);
    std::shared_ptr<RenderSceneCacheEntry> entry;
    {
        std::lock_guard<std::mutex> lock(handle->render_scene_cache_mutex);
        const auto found = handle->render_scene_cache.find(key);
        if (found == handle->render_scene_cache.end()) return false;
        entry = std::static_pointer_cast<RenderSceneCacheEntry>(found->second);
        entry->last_used = ++handle->render_scene_cache_clock;
    }

    renderer.cached_scene = std::move(entry);
    renderer.min_x = renderer.cached_scene->min_x;
    renderer.min_y = renderer.cached_scene->min_y;
    renderer.max_x = renderer.cached_scene->max_x;
    renderer.max_y = renderer.cached_scene->max_y;
    std::copy(renderer.cached_scene->diagnostics.begin(), renderer.cached_scene->diagnostics.end(), renderer.diagnostics);
    return true;
}

void store_cached_render_scene(ScHandle* handle, int32_t clip_index, int32_t frame_index,
                               const Renderer& renderer, uint64_t expected_generation) {
    if (!handle || clip_index < 0 || frame_index < 0) return;
    auto entry = std::make_shared<RenderSceneCacheEntry>();
    entry->triangles = renderer.triangles;
    entry->masks = renderer.masks;
    entry->min_x = renderer.min_x;
    entry->min_y = renderer.min_y;
    entry->max_x = renderer.max_x;
    entry->max_y = renderer.max_y;
    std::copy(std::begin(renderer.diagnostics), std::end(renderer.diagnostics), entry->diagnostics.begin());
    entry->byte_size = entry->triangles.size() * sizeof(RenderTriangle);
    for (const RenderMask& mask : entry->masks) {
        entry->byte_size += sizeof(RenderMask) + mask.triangles.size() * sizeof(RenderTriangle);
    }
    if (entry->byte_size > kRenderSceneCacheLimitBytes) return;

    const uint64_t key = render_scene_cache_key(clip_index, frame_index);
    std::lock_guard<std::mutex> lock(handle->render_scene_cache_mutex);

    if (expected_generation != handle->render_scene_cache_generation) return;
    const auto previous = handle->render_scene_cache.find(key);
    if (previous != handle->render_scene_cache.end()) {
        const auto size = handle->render_scene_cache_sizes.find(key);
        if (size != handle->render_scene_cache_sizes.end()) {
            handle->render_scene_cache_bytes -= size->second;
            handle->render_scene_cache_sizes.erase(size);
        }
        handle->render_scene_cache.erase(previous);
    }
    entry->last_used = ++handle->render_scene_cache_clock;
    handle->render_scene_cache_bytes += entry->byte_size;
    handle->render_scene_cache_sizes[key] = entry->byte_size;
    handle->render_scene_cache.emplace(key, std::static_pointer_cast<void>(entry));

    while (!handle->render_scene_cache.empty() &&
           (handle->render_scene_cache_bytes > kRenderSceneCacheLimitBytes ||
            handle->render_scene_cache.size() > kRenderSceneCacheLimitEntries)) {
        auto oldest = handle->render_scene_cache.end();
        for (auto it = handle->render_scene_cache.begin(); it != handle->render_scene_cache.end(); ++it) {
            const auto candidate = std::static_pointer_cast<RenderSceneCacheEntry>(it->second);
            const auto current = oldest == handle->render_scene_cache.end()
                ? std::shared_ptr<RenderSceneCacheEntry>{}
                : std::static_pointer_cast<RenderSceneCacheEntry>(oldest->second);
            if (oldest == handle->render_scene_cache.end() ||
                candidate->last_used < current->last_used) oldest = it;
        }
        if (oldest == handle->render_scene_cache.end()) break;
        const auto size = handle->render_scene_cache_sizes.find(oldest->first);
        if (size != handle->render_scene_cache_sizes.end()) {
            handle->render_scene_cache_bytes -= size->second;
            handle->render_scene_cache_sizes.erase(size);
        }
        handle->render_scene_cache.erase(oldest);
    }
}

void clear_cached_render_scenes(ScHandle* handle) {
    if (!handle) return;
    std::lock_guard<std::mutex> lock(handle->render_scene_cache_mutex);
    handle->render_scene_cache.clear();
    handle->render_scene_cache_sizes.clear();
    handle->render_scene_cache_bytes = 0;
    ++handle->render_scene_cache_generation;
}

}

#include "sc_ffi_internal.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <cstdlib>
#include <limits>
#include <stdexcept>
#include <utility>

using namespace sc::flash;
using namespace scffi;

namespace {
int32_t start_render_task(ScHandle* handle, int32_t clip_index, int32_t frame_index,
                          int32_t max_dimension, int32_t layer_filter_mode,
                          int32_t layer_filter_index, const char** error) {
    if (error) *error = nullptr;
    if (!handle) {
        g_last_error = "The .sc document is closed";
        if (error) *error = g_last_error.c_str();
        return 0;
    }
    try {
        auto task = std::make_shared<ScRenderTask>();
        task->id = handle->next_render_task_id++;
        if (task->id <= 0) {
            handle->next_render_task_id = 2;
            task->id = 1;
        }
        handle->render_tasks.push_back(task);
        try {
            task->worker = std::thread([handle, task, clip_index, frame_index, max_dimension,
                                        layer_filter_mode, layer_filter_index]() {
                try {
                    if (layer_filter_mode == 1) {
                        task->pixels = sc_render_frame_rgba_excluding_layer(
                            handle, clip_index, frame_index, layer_filter_index, max_dimension,
                            &task->width, &task->height, &task->scale,
                            &task->origin_x, &task->origin_y, task->diagnostics.data());
                    } else if (layer_filter_mode == 2) {
                        task->pixels = sc_render_frame_rgba_only_layer(
                            handle, clip_index, frame_index, layer_filter_index, max_dimension,
                            &task->width, &task->height, &task->scale,
                            &task->origin_x, &task->origin_y, task->diagnostics.data());
                    } else {
                        task->pixels = sc_render_frame_rgba(
                            handle, clip_index, frame_index, max_dimension,
                            &task->width, &task->height, &task->scale,
                            &task->origin_x, &task->origin_y, task->diagnostics.data());
                    }
                    task->status.store(1, std::memory_order_release);
                } catch (const std::exception& e) {
                    task->error = e.what();
                    task->status.store(-1, std::memory_order_release);
                } catch (...) {
                    task->error = "Unknown error while rendering .sc frame";
                    task->status.store(-1, std::memory_order_release);
                }
            });
        } catch (...) {
            handle->render_tasks.pop_back();
            throw;
        }
        return task->id;
    } catch (const std::exception& e) {
        g_last_error = e.what();
    } catch (...) {
        g_last_error = "Could not start background render";
    }
    if (error) *error = g_last_error.c_str();
    return 0;
}
}

int32_t sc_render_start(ScHandle* handle, int32_t clip_index, int32_t frame_index,
                        int32_t max_dimension, const char** error) {
    return start_render_task(handle, clip_index, frame_index, max_dimension, 0, -1, error);
}

int32_t sc_render_start_excluding_layer(ScHandle* handle, int32_t clip_index, int32_t frame_index,
                                        int32_t excluded_layer_index, int32_t max_dimension,
                                        const char** error) {
    if (excluded_layer_index < 0) {
        g_last_error = "Invalid excluded layer index";
        if (error) *error = g_last_error.c_str();
        return 0;
    }
    return start_render_task(handle, clip_index, frame_index, max_dimension, 1, excluded_layer_index, error);
}

int32_t sc_render_start_only_layer(ScHandle* handle, int32_t clip_index, int32_t frame_index,
                                   int32_t only_layer_index, int32_t max_dimension,
                                   const char** error) {
    if (only_layer_index < 0) {
        g_last_error = "Invalid only-layer index";
        if (error) *error = g_last_error.c_str();
        return 0;
    }
    return start_render_task(handle, clip_index, frame_index, max_dimension, 2, only_layer_index, error);
}

int32_t sc_render_status(ScHandle* handle, int32_t task_id) {
    if (!handle || task_id <= 0) return -1;
    for (const auto& task : handle->render_tasks) {
        if (task && task->id == task_id) return task->status.load(std::memory_order_acquire);
    }
    return -1;
}
int32_t sc_render_finish(ScHandle* handle, int32_t task_id, uint8_t** pixels,
                         int32_t* width, int32_t* height, float* scale,
                         float* origin_x, float* origin_y, int32_t* diagnostics8,
                         const char** error) {
    if (error) *error = nullptr;
    if (pixels) *pixels = nullptr;
    if (width) *width = 0;
    if (height) *height = 0;
    if (!handle || task_id <= 0) {
        g_last_error = "Invalid background render task";
        if (error) *error = g_last_error.c_str();
        return -1;
    }
    for (const auto& task : handle->render_tasks) {
        if (!task || task->id != task_id) continue;
        const int32_t status = task->status.load(std::memory_order_acquire);
        if (status == 0) return 0;
        if (task->worker.joinable()) task->worker.join();
        if (status < 0) {
            g_last_error = task->error.empty() ? "Background render failed" : task->error;
            if (error) *error = g_last_error.c_str();
            return -1;
        }
        if (pixels) {
            *pixels = task->pixels;
            task->pixels = nullptr;
        }
        if (width) *width = task->width;
        if (height) *height = task->height;
        if (scale) *scale = task->scale;
        if (origin_x) *origin_x = task->origin_x;
        if (origin_y) *origin_y = task->origin_y;
        if (diagnostics8) std::copy(task->diagnostics.begin(), task->diagnostics.end(), diagnostics8);
        return 1;
    }
    g_last_error = "Background render task not found";
    if (error) *error = g_last_error.c_str();
    return -1;
}
void sc_render_release(ScHandle* handle, int32_t task_id) {
    if (!handle || task_id <= 0) return;
    auto it = std::find_if(handle->render_tasks.begin(), handle->render_tasks.end(),
        [task_id](const std::shared_ptr<ScRenderTask>& task) { return task && task->id == task_id; });
    if (it == handle->render_tasks.end()) return;
    if ((*it)->worker.joinable()) (*it)->worker.join();
    std::free((*it)->pixels);
    (*it)->pixels = nullptr;
    handle->render_tasks.erase(it);
}

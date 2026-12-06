#include "sc_ffi_internal.h"

#include <cstdlib>
#include <exception>
#include <memory>
#include <mutex>
#include <string>
#include <thread>

using namespace sc::flash;
using namespace scffi;

ScHandle* sc_open(const char* path, const char** error) {
    if (error) *error = nullptr;
    if (!path) {
        g_last_error = "Path is null";
        if (error) *error = g_last_error.c_str();
        return nullptr;
    }
    try {
        std::lock_guard<std::mutex> load_lock(g_open_load_mutex);
        return load_sc_document(path).release();
    } catch (const std::exception& e) {
        g_last_error = e.what();
        if (error) *error = g_last_error.c_str();
        return nullptr;
    } catch (...) {
        g_last_error = "Unknown error while loading .sc";
        if (error) *error = g_last_error.c_str();
        return nullptr;
    }
}

int32_t sc_open_start(const char* path, const char** error) {
    if (error) *error = nullptr;
    if (!path || !*path) {
        g_last_error = "Path is null";
        if (error) *error = g_last_error.c_str();
        return 0;
    }

    try {
        auto task = std::make_shared<ScOpenTask>();
        const int32_t id = g_next_open_task_id.fetch_add(1, std::memory_order_relaxed);
        if (id <= 0) throw std::runtime_error("Too many concurrent .sc open tasks");
        {
            std::lock_guard<std::mutex> lock(g_open_tasks_mutex);
            g_open_tasks.emplace(id, task);
        }
        const std::string path_copy(path);
        try {
            task->worker = std::thread([task, path_copy]() {
                try {
                    std::lock_guard<std::mutex> load_lock(g_open_load_mutex);
                    task->document = load_sc_document(path_copy);
                    task->status.store(1, std::memory_order_release);
                } catch (const std::exception& e) {
                    task->error = e.what();
                    task->status.store(-1, std::memory_order_release);
                } catch (...) {
                    task->error = "Unknown error while loading .sc";
                    task->status.store(-1, std::memory_order_release);
                }
            });
        } catch (...) {
            std::lock_guard<std::mutex> lock(g_open_tasks_mutex);
            g_open_tasks.erase(id);
            throw;
        }
        return id;
    } catch (const std::exception& e) {
        g_last_error = e.what();
        if (error) *error = g_last_error.c_str();
        return 0;
    } catch (...) {
        g_last_error = "Could not start .sc loading";
        if (error) *error = g_last_error.c_str();
        return 0;
    }
}

int32_t sc_open_status(int32_t task_id) {
    std::shared_ptr<ScOpenTask> task;
    {
        std::lock_guard<std::mutex> lock(g_open_tasks_mutex);
        auto found = g_open_tasks.find(task_id);
        if (found == g_open_tasks.end()) return -1;
        task = found->second;
    }
    return task->status.load(std::memory_order_acquire);
}

ScHandle* sc_open_finish(int32_t task_id, const char** error) {
    if (error) *error = nullptr;
    std::shared_ptr<ScOpenTask> task;
    {
        std::lock_guard<std::mutex> lock(g_open_tasks_mutex);
        auto found = g_open_tasks.find(task_id);
        if (found == g_open_tasks.end()) {
            g_last_error = "Unknown .sc loading task";
            if (error) *error = g_last_error.c_str();
            return nullptr;
        }
        task = found->second;
    }
    if (task->status.load(std::memory_order_acquire) == 0) {
        g_last_error = "The .sc file is still loading";
        if (error) *error = g_last_error.c_str();
        return nullptr;
    }
    if (task->worker.joinable()) task->worker.join();
    {
        std::lock_guard<std::mutex> lock(g_open_tasks_mutex);
        g_open_tasks.erase(task_id);
    }
    if (task->status.load(std::memory_order_acquire) != 1 || !task->document) {
        g_last_error = task->error.empty() ? "Unknown error while loading .sc" : task->error;
        if (error) *error = g_last_error.c_str();
        return nullptr;
    }
    return task->document.release();
}

void sc_close(ScHandle* handle) {
    if (!handle) return;
    invalidate_frame_range_cache();

    for (const auto& task : handle->save_tasks) {
        if (task && task->worker.joinable()) task->worker.join();
    }
    for (const auto& task : handle->render_tasks) {
        if (!task) continue;
        if (task->worker.joinable()) task->worker.join();
        std::free(task->pixels);
        task->pixels = nullptr;
    }
    delete handle;
}

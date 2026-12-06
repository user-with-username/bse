#include "sc_ffi_internal.h"

#include <algorithm>
#include <array>
#include <filesystem>
#include <fstream>
#include <mutex>
#include <stdexcept>
#include <string>
#include <utility>

using namespace sc::flash;
using namespace scffi;

int32_t sc_document_format(ScHandle* handle) {
    if (!handle) return 0;
    return handle->is_sc2 ? 2 : 1;
}

int32_t sc_document_sc2_version(ScHandle* handle) {
    if (!handle || !handle->is_sc2) return 0;
    return static_cast<int32_t>(handle->swf.sc2_compile_settings.version);
}

int32_t sc_document_has_lowres_textures(ScHandle* handle) {
    return handle && !handle->is_sc2 && handle->save_lowres_textures ? 1 : 0;
}

uint32_t sc_document_save_flags(ScHandle* handle) {
    if (!handle) return 0;
    if (handle->is_sc2) {
        uint32_t flags = 0;
        if (handle->swf.sc2_compile_settings.use_half_precision_matrices) flags |= (1u << 0);
        if (handle->swf.sc2_compile_settings.use_short_frames) flags |= (1u << 1);
        if (handle->swf.sc2_compile_settings.use_external_matrix_banks) flags |= (1u << 2);
        return flags;
    }
    uint32_t flags = 0;
    if (handle->swf.use_precision_matrix) flags |= (1u << 3);
    if (handle->save_lowres_textures) flags |= (1u << 4);
    return flags;
}

int32_t sc_document_save_compression(ScHandle* handle) {
    return handle ? handle->save_compression : 0;
}

int32_t sc_save_configure(ScHandle* handle, int32_t compression, int32_t sc2_version, uint32_t flags) {
    if (!handle) return 0;
    if (compression < 0 || compression > 2) return 0;
    if (handle->is_sc2 && sc2_version != 5 && sc2_version != 6) return 0;
    handle->save_compression = compression;
    if (handle->is_sc2) {
        handle->swf.sc2_compile_settings.version = static_cast<Sc2CompileSettings::Version>(sc2_version);
        handle->swf.sc2_compile_settings.use_half_precision_matrices = (flags & (1u << 0)) != 0;
        handle->swf.sc2_compile_settings.use_short_frames = (flags & (1u << 1)) != 0;
        handle->swf.sc2_compile_settings.use_external_matrix_banks = (flags & (1u << 2)) != 0;
    } else {
        handle->swf.use_precision_matrix = (flags & (1u << 3)) != 0;
        handle->save_lowres_textures = (flags & (1u << 4)) != 0;
    }
    return 1;
}

namespace {
Signature selected_signature(const ScHandle* handle) {
    if (!handle) return Signature::Zstandard;
    switch (handle->save_compression) {
        case 1: return Signature::Lzma;
        case 2: return Signature::Lzham;
        default: return Signature::Zstandard;
    }
}
}

int32_t sc_save_start(ScHandle* handle, const char* path, const char** error) {
    if (error) *error = nullptr;
    if (!handle || !path || !*path) {
        g_last_error = "Invalid save target";
        if (error) *error = g_last_error.c_str();
        return 0;
    }

    try {
        auto task = std::make_shared<ScSaveTask>();
        task->id = handle->next_save_task_id++;
        if (task->id <= 0) {
            handle->next_save_task_id = 2;
            task->id = 1;
        }
        handle->save_tasks.push_back(task);
        const std::string output_path(path);
        try {
            task->worker = std::thread([handle, task, output_path]() {
#if defined(__ANDROID__)

#endif
                try {
                    if (handle->is_sc2) {
                        handle->swf.save_sc2(std::filesystem::path(output_path));
                    } else {
                        handle->swf.save(
                            std::filesystem::path(output_path),
                            selected_signature(handle),
                            handle->save_lowres_textures);
                    }
                    task->status.store(1, std::memory_order_release);
                } catch (const std::exception& e) {
                    task->error = e.what();
                    task->status.store(-1, std::memory_order_release);
                } catch (...) {
                    task->error = "Unknown error while saving .sc";
                    task->status.store(-1, std::memory_order_release);
                }
            });
        } catch (...) {
            handle->save_tasks.pop_back();
            throw;
        }
        return task->id;
    } catch (const std::exception& e) {
        g_last_error = e.what();
    } catch (...) {
        g_last_error = "Could not start background save";
    }
    if (error) *error = g_last_error.c_str();
    return 0;
}

int32_t sc_save_status(ScHandle* handle, int32_t task_id) {
    if (!handle || task_id <= 0) return -1;
    for (const auto& task : handle->save_tasks) {
        if (task && task->id == task_id) return task->status.load(std::memory_order_acquire);
    }
    return -1;
}

const char* sc_save_error(ScHandle* handle, int32_t task_id) {
    if (!handle || task_id <= 0) return "Save task not found";
    for (const auto& task : handle->save_tasks) {
        if (task && task->id == task_id) {
            if (task->status.load(std::memory_order_acquire) != -1) return "";
            return task->error.c_str();
        }
    }
    return "Save task not found";
}

void sc_save_release(ScHandle* handle, int32_t task_id) {
    if (!handle || task_id <= 0) return;
    auto it = std::find_if(handle->save_tasks.begin(), handle->save_tasks.end(),
        [task_id](const std::shared_ptr<ScSaveTask>& task) { return task && task->id == task_id; });
    if (it == handle->save_tasks.end()) return;
    if ((*it)->worker.joinable()) (*it)->worker.join();
    handle->save_tasks.erase(it);
}

int32_t sc_save(ScHandle* handle, const char* path, const char** error) {
    if (error) *error = nullptr;
    if (!handle || !path || !*path) {
        g_last_error = "Invalid save target";
        if (error) *error = g_last_error.c_str();
        return 0;
    }
    try {
        if (handle->is_sc2) handle->swf.save_sc2(std::filesystem::path(path));
        else handle->swf.save(
            std::filesystem::path(path),
            selected_signature(handle),
            handle->save_lowres_textures);
        return 1;
    } catch (const std::exception& e) {
        g_last_error = e.what();
        if (error) *error = g_last_error.c_str();
        return 0;
    } catch (...) {
        g_last_error = "Unknown error while saving .sc";
        if (error) *error = g_last_error.c_str();
        return 0;
    }
}

void sc_free(void* ptr) { std::free(ptr); }

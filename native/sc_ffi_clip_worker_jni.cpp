#include "sc_ffi.h"

#include <jni.h>
#include <algorithm>
#include <cstdint>
#include <cstring>
#include <limits>
#include <string>
#include <vector>

namespace {
void throw_java(JNIEnv* env, const char* message) {
    jclass exception = env->FindClass("java/lang/IllegalStateException");
    if (exception) env->ThrowNew(exception, message ? message : "Native clip preparation failed");
}
}

extern "C" JNIEXPORT jlong JNICALL
Java_com_slop_bse_ScClipNative_openDocument(JNIEnv* env, jobject, jstring path_value) {
    if (!path_value) {
        throw_java(env, "Missing .sc document path");
        return 0;
    }
    const char* path = env->GetStringUTFChars(path_value, nullptr);
    if (!path) return 0;
    const char* error = nullptr;
    ScHandle* handle = sc_open(path, &error);
    env->ReleaseStringUTFChars(path_value, path);
    if (!handle) {
        throw_java(env, error ? error : "Could not open .sc document for background preparation");
        return 0;
    }
    return reinterpret_cast<jlong>(handle);
}

extern "C" JNIEXPORT jint JNICALL
Java_com_slop_bse_ScClipNative_movieClipCount(JNIEnv*, jobject, jlong address, jint clip_index) {
    auto* handle = reinterpret_cast<ScHandle*>(address);
    return handle ? sc_movieclip_frame_count(handle, clip_index) : -1;
}

extern "C" JNIEXPORT jbyteArray JNICALL
Java_com_slop_bse_ScClipNative_renderFrame(JNIEnv* env, jobject, jlong address,
                                            jint clip_index, jint frame_index,
                                            jint max_dimension) {
    auto* handle = reinterpret_cast<ScHandle*>(address);
    if (!handle) {
        throw_java(env, "The background .sc document is closed");
        return nullptr;
    }

    int32_t width = 0;
    int32_t height = 0;
    float scale = 1.f;
    float origin_x = 0.f;
    float origin_y = 0.f;
    int32_t diagnostics[8]{};
    uint8_t* pixels = sc_render_frame_rgba(
        handle, clip_index, frame_index, max_dimension,
        &width, &height, &scale, &origin_x, &origin_y, diagnostics);

    constexpr size_t header_size = 13u * sizeof(int32_t);
    size_t pixel_size = 0;
    if (pixels && width > 0 && height > 0) {
        const uint64_t expected = static_cast<uint64_t>(width) *
            static_cast<uint64_t>(height) * 4u;
        if (expected > static_cast<uint64_t>(std::numeric_limits<jsize>::max()) - header_size) {
            sc_free(pixels);
            throw_java(env, "Rendered frame is too large for the Android background cache");
            return nullptr;
        }
        pixel_size = static_cast<size_t>(expected);
    } else {
        width = 0;
        height = 0;
    }

    const size_t total_size = header_size + pixel_size;
    if (total_size > static_cast<size_t>(std::numeric_limits<jsize>::max())) {
        if (pixels) sc_free(pixels);
        throw_java(env, "Rendered frame exceeds the Android byte-array limit");
        return nullptr;
    }

    std::vector<uint8_t> packed(total_size, 0);
    size_t offset = 0;
    auto append = [&](const void* value, size_t size) {
        std::memcpy(packed.data() + offset, value, size);
        offset += size;
    };
    append(&width, sizeof(width));
    append(&height, sizeof(height));
    append(&scale, sizeof(scale));
    append(&origin_x, sizeof(origin_x));
    append(&origin_y, sizeof(origin_y));
    append(diagnostics, sizeof(diagnostics));
    if (pixel_size > 0) std::memcpy(packed.data() + header_size, pixels, pixel_size);
    if (pixels) sc_free(pixels);

    jbyteArray result = env->NewByteArray(static_cast<jsize>(total_size));
    if (!result) return nullptr;
    env->SetByteArrayRegion(result, 0, static_cast<jsize>(total_size),
                            reinterpret_cast<const jbyte*>(packed.data()));
    return result;
}

extern "C" JNIEXPORT void JNICALL
Java_com_slop_bse_ScClipNative_closeDocument(JNIEnv*, jobject, jlong address) {
    auto* handle = reinterpret_cast<ScHandle*>(address);
    if (handle) sc_close(handle);
}

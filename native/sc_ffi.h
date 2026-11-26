#pragma once

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#if defined(_WIN32)
#define SC_API __declspec(dllexport)
#else
#define SC_API __attribute__((visibility("default")))
#endif

typedef struct ScHandle ScHandle;

SC_API ScHandle* sc_open(const char* path, const char** error);
SC_API void sc_close(ScHandle* handle);

SC_API int32_t sc_sprite_count(ScHandle* handle);
SC_API const char* sc_sprite_name(ScHandle* handle, int32_t index);
SC_API int32_t sc_sprite_width(ScHandle* handle, int32_t index);
SC_API int32_t sc_sprite_height(ScHandle* handle, int32_t index);

/// RGBA8888 bytes. Caller must sc_free() the pointer.
SC_API uint8_t* sc_sprite_rgba(ScHandle* handle, int32_t index, int32_t* width, int32_t* height);
SC_API void sc_free(void* ptr);

#ifdef __cplusplus
}
#endif

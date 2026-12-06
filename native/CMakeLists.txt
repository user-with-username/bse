cmake_minimum_required(VERSION 3.22)
project(scflash_ffi LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

if(ANDROID)
  add_compile_options(-fexceptions -frtti -Wno-error -Wno-pedantic)
  add_compile_definitions(_LIBCPP_ENABLE_CXX17_REMOVED_FEATURES)
endif()

set(WK_BUILD_SHARED OFF CACHE BOOL "" FORCE)
set(WK_PREFERRED_CPU_FEATURES "DEFAULT" CACHE STRING "" FORCE)
set(WK_USE_BUILTIN_OPENCL OFF CACHE BOOL "" FORCE)
set(SC_FLASH_BUILD_TOOLS OFF CACHE BOOL "" FORCE)
set(SC_COMPRESSION_BUILD_CLI OFF CACHE BOOL "" FORCE)
set(FLATBUFFERS_BUILD_FLATC OFF CACHE BOOL "" FORCE)
set(FLATBUFFERS_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(FLATBUFFERS_INSTALL OFF CACHE BOOL "" FORCE)
set(FLATBUFFERS_BUILD_FLATLIB ON CACHE BOOL "" FORCE)

include(FetchContent)

set(FLATC_VERSION "25.12.19")
set(FLATC_HOST_DIR "${CMAKE_BINARY_DIR}/flatc-host")
if(CMAKE_HOST_WIN32)
  set(FLATC_URL "https://github.com/google/flatbuffers/releases/download/v${FLATC_VERSION}/Windows.flatc.binary.zip")
  set(FLATC_BIN "${FLATC_HOST_DIR}/flatc.exe")
elseif(CMAKE_HOST_APPLE)
  set(FLATC_URL "https://github.com/google/flatbuffers/releases/download/v${FLATC_VERSION}/Mac.flatc.binary.zip")
  set(FLATC_BIN "${FLATC_HOST_DIR}/flatc")
else()
  set(FLATC_URL "https://github.com/google/flatbuffers/releases/download/v${FLATC_VERSION}/Linux.flatc.binary.g++-13.zip")
  set(FLATC_BIN "${FLATC_HOST_DIR}/flatc")
endif()

if(NOT EXISTS "${FLATC_BIN}")
  set(FLATC_ZIP "${CMAKE_BINARY_DIR}/flatc-host.zip")
  message(STATUS "Downloading host flatc from ${FLATC_URL}")
  file(DOWNLOAD "${FLATC_URL}" "${FLATC_ZIP}" SHOW_PROGRESS STATUS DOWNLOAD_STATUS)
  list(GET DOWNLOAD_STATUS 0 DOWNLOAD_CODE)
  if(NOT DOWNLOAD_CODE EQUAL 0)
    list(GET DOWNLOAD_STATUS 1 DOWNLOAD_MSG)
    message(FATAL_ERROR "Failed to download flatc: ${DOWNLOAD_MSG}")
  endif()
  file(MAKE_DIRECTORY "${FLATC_HOST_DIR}")
  file(ARCHIVE_EXTRACT INPUT "${FLATC_ZIP}" DESTINATION "${FLATC_HOST_DIR}")
endif()

set(FLATBUFFERS_FLATC_EXECUTABLE "${FLATC_BIN}" CACHE FILEPATH "" FORCE)
set(FLATC "${FLATC_BIN}" CACHE FILEPATH "" FORCE)

if(NOT TARGET flatc)
  add_executable(flatc IMPORTED GLOBAL)
  set_target_properties(flatc PROPERTIES IMPORTED_LOCATION "${FLATC_BIN}")
endif()

FetchContent_Declare(
  flatbuffers
  GIT_REPOSITORY https://github.com/google/flatbuffers.git
  GIT_TAG v${FLATC_VERSION}
)
set(FLATBUFFERS_BUILD_FLATC OFF)
FetchContent_MakeAvailable(flatbuffers)

# SupercellFlash declares these dependencies with moving `main` refs. Declare
# them first so this Android build remains reproducible with known snapshots.
FetchContent_Declare(
  WorkshopCore
  GIT_REPOSITORY https://github.com/sc-workshop/Workshop-Core.git
  GIT_TAG 1078ba1aba8148e0b6808ad1044909e5e5e8036e
)
FetchContent_Declare(
  supercell-compression
  GIT_REPOSITORY https://github.com/sc-workshop/SupercellCompression.git
  GIT_TAG 67d37a8da0d676d5cb7ba23b27217ca531ce8dd0
)
FetchContent_Declare(
  supercell-texture
  GIT_REPOSITORY https://github.com/sc-workshop/SupercellTexture.git
  GIT_TAG ebd2b0e91f3114e40453c99d26d52cdb0d3cbf2c
)

FetchContent_Declare(
  SupercellFlash
  GIT_REPOSITORY https://github.com/sc-workshop/SupercellFlash.git
  GIT_TAG 41e894d5a20cc17e47fe32db3106c4c1bec60a3e
)
# Make the pinned compression dependency available before SupercellFlash so
# we can cap its default save-time Zstandard settings for mobile devices.
FetchContent_MakeAvailable(WorkshopCore)
FetchContent_MakeAvailable(supercell-compression)

# Upstream currently selects Zstandard level 16 and defaults to every logical
# CPU in the device. That produces unnecessarily long, memory-heavy .sc saves
# on phones. Level 3 is still standard Zstandard (fully game-compatible), but
# considerably faster; one Zstd worker avoids saturating mobile CPUs.
set(SC_ZSTD_COMPRESSOR_SOURCE
  "${supercell-compression_SOURCE_DIR}/supercell-compression/source/compression/backend/sc/sc_compressor.cpp")
if(EXISTS "${SC_ZSTD_COMPRESSOR_SOURCE}")
  file(READ "${SC_ZSTD_COMPRESSOR_SOURCE}" SC_ZSTD_COMPRESSOR_TEXT)
  string(FIND "${SC_ZSTD_COMPRESSOR_TEXT}" "props.compression_level = 16;" SC_ZSTD_OLD_POLICY_POSITION)
  if(NOT SC_ZSTD_OLD_POLICY_POSITION EQUAL -1)
    string(REPLACE
      "props.compression_level = 16;"
      "props.compression_level = 3;\n\t\t\t\t\tprops.workers_count = 1;"
      SC_ZSTD_COMPRESSOR_TEXT
      "${SC_ZSTD_COMPRESSOR_TEXT}")
    file(WRITE "${SC_ZSTD_COMPRESSOR_SOURCE}" "${SC_ZSTD_COMPRESSOR_TEXT}")
  else()
    string(FIND "${SC_ZSTD_COMPRESSOR_TEXT}" "props.compression_level = 3;" SC_ZSTD_NEW_POLICY_POSITION)
    if(SC_ZSTD_NEW_POLICY_POSITION EQUAL -1)
      message(FATAL_ERROR "Unable to apply the mobile Zstandard save policy to SupercellCompression")
    endif()
  endif()
else()
  message(FATAL_ERROR "SupercellCompression Zstandard source was not populated")
endif()

FetchContent_MakeAvailable(SupercellFlash)

add_library(scflash SHARED
  sc_ffi_runtime.cpp
  sc_ffi_texture_cache.cpp
  sc_ffi_model.cpp
  sc_ffi_document_load.cpp
  sc_ffi_document_open.cpp
  sc_ffi_document_save.cpp
  sc_ffi_library.cpp
  sc_ffi_timeline_layers.cpp
  sc_ffi_timeline_frames.cpp
  sc_ffi_render_cache.cpp
  sc_ffi_render_collect.cpp
  sc_ffi_render_raster.cpp
  sc_ffi_render_hit_test.cpp
  sc_ffi_render_bounds.cpp
  sc_ffi_render_hit_api.cpp
  sc_ffi_render_api.cpp
  sc_ffi_render_tasks.cpp
  sc_ffi_text_fields.cpp
  sc_ffi_modifiers.cpp
  sc_ffi_bitmap_import.cpp
  sc_ffi_texture_compact.cpp
  sc_ffi_vector_geometry.cpp
  sc_ffi_vector_shape.cpp
)
if(ANDROID)
  target_sources(scflash PRIVATE sc_ffi_clip_worker_jni.cpp)
endif()
target_include_directories(scflash PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(scflash PRIVATE supercell::flash)
target_compile_features(scflash PRIVATE cxx_std_20)

if(ANDROID)
  target_link_libraries(scflash PRIVATE log android)
endif()

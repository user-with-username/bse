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

FetchContent_Declare(
  SupercellFlash
  GIT_REPOSITORY https://github.com/sc-workshop/SupercellFlash.git
  GIT_TAG main
)
FetchContent_MakeAvailable(SupercellFlash)

add_library(scflash SHARED sc_ffi.cpp)
target_include_directories(scflash PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(scflash PRIVATE supercell::flash)
target_compile_features(scflash PRIVATE cxx_std_20)

if(ANDROID)
  target_link_libraries(scflash PRIVATE log android)
endif()

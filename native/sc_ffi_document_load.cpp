#include "sc_ffi_internal.h"

#include <algorithm>
#include <array>
#include <filesystem>
#include <fstream>
#include <mutex>
#include <stdexcept>
#include <string>
#include <string_view>
#include <utility>

using namespace sc::flash;
using namespace scffi;

namespace scffi {
namespace {
constexpr std::string_view kLegacyVectorMetadataPrefix = "__BSE_VECTOR_META_V1__:";

bool is_legacy_vector_metadata_clip(const SupercellSWF& swf, const MovieClip& clip) {
    if (clip.frames.empty() || !clip.childrens.empty() || !clip.frame_elements.empty()) return false;
    if (std::any_of(swf.exports.begin(), swf.exports.end(), [&clip](const ExportName& item) {
        return item.id == clip.id;
    })) return false;

    for (const MovieClipFrame& frame : clip.frames) {
        if (frame.elements_count != 0) return false;
        const std::string label = frame.label.string();
        if (label.size() < kLegacyVectorMetadataPrefix.size() ||
            label.compare(0, kLegacyVectorMetadataPrefix.size(), kLegacyVectorMetadataPrefix) != 0) return false;
    }
    return true;
}

void discard_legacy_vector_metadata(SupercellSWF& swf) {
    swf.movieclips.erase(std::remove_if(swf.movieclips.begin(), swf.movieclips.end(),
        [&swf](const MovieClip& clip) { return is_legacy_vector_metadata_clip(swf, clip); }),
        swf.movieclips.end());
}

constexpr std::string_view kLegacyGroupInstancePrefix = "__BSE_GROUP_V1__:";

std::string legacy_group_display_name(const std::string& stored_name, uint16_t object_id) {
    if (!std::string_view(stored_name).starts_with(kLegacyGroupInstancePrefix)) return stored_name;

    std::string_view payload(stored_name);
    payload.remove_prefix(kLegacyGroupInstancePrefix.size());
    if (payload.starts_with("H:")) {
        payload.remove_prefix(2);
        if ((payload.size() & 1u) == 0) {
            auto nibble = [](char value) -> int {
                if (value >= '0' && value <= '9') return value - '0';
                if (value >= 'A' && value <= 'F') return value - 'A' + 10;
                if (value >= 'a' && value <= 'f') return value - 'a' + 10;
                return -1;
            };
            std::string decoded;
            decoded.reserve(payload.size() / 2);
            bool valid = true;
            for (size_t i = 0; i < payload.size(); i += 2) {
                const int high = nibble(payload[i]);
                const int low = nibble(payload[i + 1]);
                if (high < 0 || low < 0) {
                    valid = false;
                    break;
                }
                decoded.push_back(static_cast<char>((high << 4) | low));
            }
            if (valid && !decoded.empty()) return decoded;
        }
        return "MovieClip_" + std::to_string(object_id);
    }
    if (!payload.empty()) return std::string(payload);
    return "MovieClip_" + std::to_string(object_id);
}

void discard_legacy_group_markers(SupercellSWF& swf) {
    for (MovieClip& clip : swf.movieclips) {
        for (DisplayObjectInstance& child : clip.childrens) {
            if (child.name.empty()) continue;
            const std::string stored_name = child.name.string();
            if (!std::string_view(stored_name).starts_with(kLegacyGroupInstancePrefix)) continue;
            const std::string display_name = legacy_group_display_name(stored_name, child.id);
            child.name = make_limited_swf_string(display_name.c_str());
        }
    }
}

uint32_t read_sc_version_header(const std::filesystem::path& path) {

    std::ifstream input(path, std::ios::binary);
    if (!input) throw std::runtime_error("Failed to open .sc file");
    std::array<uint8_t, 6> header{};
    input.read(reinterpret_cast<char*>(header.data()), static_cast<std::streamsize>(header.size()));
    if (input.gcount() != static_cast<std::streamsize>(header.size())) {
        throw std::runtime_error("Invalid or truncated .sc header");
    }

    const uint32_t version_be =
        (static_cast<uint32_t>(header[2]) << 24) |
        (static_cast<uint32_t>(header[3]) << 16) |
        (static_cast<uint32_t>(header[4]) << 8) |
        static_cast<uint32_t>(header[5]);
    if (version_be <= 4) return version_be;

    const uint32_t version_swapped =
        (static_cast<uint32_t>(header[5]) << 24) |
        (static_cast<uint32_t>(header[4]) << 16) |
        (static_cast<uint32_t>(header[3]) << 8) |
        static_cast<uint32_t>(header[2]);
    return version_swapped >= 5 ? version_swapped : version_be;
}

std::unique_ptr<ScHandle> load_sc_document_impl(const std::string& path) {
    const std::filesystem::path source_path(path);
    const uint32_t version = read_sc_version_header(source_path);
    if (version > static_cast<uint32_t>(Sc2CompileSettings::Version::Unknown1)) {
        throw std::runtime_error("This SC2 version is newer than the versions supported by SupercellFlash");
    }

    auto handle = std::make_unique<ScHandle>();
    handle->is_sc2 = version >= static_cast<uint32_t>(Sc2CompileSettings::Version::Basic);

    handle->swf.low_memory_usage_mode = false;
    handle->swf.load(source_path);
    discard_legacy_vector_metadata(handle->swf);
    discard_legacy_group_markers(handle->swf);

    if (!handle->is_sc2 && (handle->swf.use_low_resolution || handle->swf.use_multi_resolution)) {
        const auto lowres_name = source_path.stem().string() +
            handle->swf.low_resolution_suffix.string() + "_tex.sc";
        const auto lowres_path = source_path.parent_path() / lowres_name;
        std::error_code lowres_error;
        handle->save_lowres_textures = std::filesystem::exists(lowres_path, lowres_error) && !lowres_error;
    }

    rebuild_symbol_indices(handle.get());
    cache_textures(handle.get());
    build_sprites(handle.get());

    warmup_document_first_clip(handle.get());
    return handle;
}
}
std::unique_ptr<ScHandle> load_sc_document(const std::string& path) {
    return load_sc_document_impl(path);
}
}

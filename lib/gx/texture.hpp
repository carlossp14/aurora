#pragma once

#include "gx.hpp"

#include <array>
#include <cstddef>
#include <cstdint>

namespace aurora::gx {
struct TextureStats {
  uint64_t uploadBytes = 0;
  uint64_t hashedBytes = 0;
  uint64_t objectHits = 0;
  uint64_t contentHits = 0;
  uint64_t replacementHits = 0;
  uint64_t misses = 0;
  uint64_t evictions = 0;
  uint64_t contentCacheBytes = 0;
  uint64_t contentCacheEntries = 0;
  uint64_t pendingLoads = 0;
  uint64_t publishes = 0;
  uint64_t publishBytes = 0;
};

const TextureStats& texture_stats() noexcept;

namespace texture {
#if defined(__ANDROID__)
constexpr uint64_t ContentCacheBudgetBytes = 32ull * 1024ull * 1024ull;
constexpr uint64_t ObjectCacheIdleFrames = 120;
#else
constexpr uint64_t ContentCacheBudgetBytes = 128ull * 1024ull * 1024ull;
constexpr uint64_t ObjectCacheIdleFrames = 600;
#endif
// Idle window for an object ID never used after the frame that created it (see sweep_object_caches).
constexpr uint64_t UnreusedObjectIdleFrames = 8;
constexpr bool AsyncTextureReplacements = true;
constexpr uint32_t ReplacementThumbnailDim = 64;
constexpr uint64_t ReplacementPublishBudgetBytes = 12ull * 1024ull * 1024ull;

size_t texture_source_size(u32 format, u32 width, u32 height, u32 mipCount) noexcept;
size_t tlut_source_size(u16 numEntries) noexcept;

// What GXCopyTex writes at its destination. The console's copy fills that
// memory with the picture; here the picture stays on the GPU, found by the
// address. Once the game frees the memory and loads something else there, the
// marker is gone, and so is the copy: a fighter's texture loaded where an
// earlier fight's shadow map had been drew as that map (white). A constant,
// not an address or a counter, so that netplay peers' memory stays equal.
// 16 bytes: the smallest copy, one tile, is 32.
constexpr std::array<uint8_t, 16> CopyMarker{0xA7, 0x45, 0x46, 0x42, 0x1C, 0x6F, 0x70, 0x79,
                                             0xD3, 0x58, 0x92, 0x0B, 0xE6, 0x31, 0x8D, 0x5A};

void invalidate_bindings() noexcept;
uint64_t current_bind_generation() noexcept;
void invalidate_replacement(uint64_t replacementId) noexcept;
void end_frame() noexcept;
void shutdown() noexcept;
void set_content_cache_budget_for_testing(uint64_t bytes) noexcept;

// Internal resolvers exposed for cache tests.
gfx::TextureHandle resolve_static_texture(const GXTexObj_& obj);
gfx::TextureHandle resolve_static_palette_texture(const GXTexObj_& obj, const GXTlutObj_& tlut);
} // namespace texture
} // namespace aurora::gx

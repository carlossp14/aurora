#pragma once

#include <aurora/aurora.h>
#include <aurora/event.h>

struct SDL_Window;
struct SDL_Renderer;

namespace aurora::window {

enum class CustomEvent {
  FutureResize,
  RefreshSurface,
  End,
};
static Uint32 operator+(Uint32 lhs, CustomEvent rhs) { return lhs + static_cast<Uint32>(rhs); }

// On Android in particular, we need to hold a mutex around critical areas like surface creation
// and presentation, so that the SDLActivity doesn't destroy the surface out from underneath us.
class SurfaceLock {
public:
  SurfaceLock() noexcept;
  ~SurfaceLock();

  SurfaceLock(const SurfaceLock&) = delete;
  SurfaceLock& operator=(const SurfaceLock&) = delete;
};

bool initialize();
bool initialize_event_watch();
bool push_custom_event(CustomEvent eventType);
void shutdown();
bool create_window(AuroraBackend backend);
bool create_renderer();
void destroy_window();
void show_window();
AuroraWindowSize get_window_size();
const AuroraEvent* poll_events();
SDL_Window* get_sdl_window();
SDL_Renderer* get_sdl_renderer();
bool is_paused() noexcept;
bool is_presentable() noexcept;
void set_surface_ready(bool ready) noexcept;
// Call under a SurfaceLock, right before making a graphics surface. False when
// the window has no native surface to make it from.
bool attach_surface() noexcept;
// The native surface was destroyed or replaced since attach_surface: the
// graphics surface is dead, even if the window is presentable again. Android
// does that around a sleep, and SDL blocks the game thread inside
// SDL_PollEvent for all of it, so is_presentable never shows it. The answer
// only stays true while the caller holds a SurfaceLock.
//
// Release a surface that is merely unpresentable only when it is stale: a
// resize is unpresentable for a moment on the same native window, and a second
// Vulkan surface on it before the first is deleted loses the device.
bool is_surface_stale() noexcept;
void set_title(const char* title);
void set_fullscreen(bool fullscreen);
bool get_fullscreen();
void set_window_size(uint32_t width, uint32_t height);
void set_window_position(uint32_t x, uint32_t y);
void center_window();
void request_frame_buffer_resize();
void set_frame_buffer_scale(float scale);
void set_frame_buffer_present_size(bool on);
void set_frame_buffer_aspect(float aspect);
void set_background_input(bool value);
}; // namespace aurora::window

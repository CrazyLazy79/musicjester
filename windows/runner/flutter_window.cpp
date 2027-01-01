#include "flutter_window.h"

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <flutter_windows.h>

#include <optional>

#include "flutter/generated_plugin_registrant.h"

namespace {
constexpr UINT kHotkeyPlayPause = 0x4D31;
constexpr UINT kHotkeyNext = 0x4D32;
constexpr UINT kHotkeyPrevious = 0x4D33;
constexpr UINT kHotkeyStop = 0x4D34;
}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  window_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "app.musicjester/window",
          &flutter::StandardMethodCodec::GetInstance());
  window_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "setMiniMode") {
          bool enabled = false;
          if (const bool* value = std::get_if<bool>(call.arguments())) {
            enabled = *value;
          }
          SetMiniMode(enabled);
          result->Success(flutter::EncodableValue(mini_mode_));
        } else if (call.method_name() == "getMiniMode") {
          result->Success(flutter::EncodableValue(mini_mode_));
        } else if (call.method_name() == "setMediaKeysEnabled") {
          bool enabled = false;
          if (const bool* value = std::get_if<bool>(call.arguments())) {
            enabled = *value;
          }
          if (enabled) {
            RegisterMediaKeys();
          } else {
            UnregisterMediaKeys();
          }
          result->Success(
              flutter::EncodableValue(media_keys_hwnd_ != nullptr));
        } else {
          result->NotImplemented();
        }
      });

  media_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "app.musicjester/media_keys",
          &flutter::StandardMethodCodec::GetInstance());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  UnregisterMediaKeys();
  window_channel_.reset();
  media_channel_.reset();
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

void FlutterWindow::SetMiniMode(bool enabled) {
  HWND hwnd = GetHandle();
  if (!hwnd) return;
  if (enabled && !mini_mode_) {
    GetWindowRect(hwnd, &normal_rect_);
    normal_maximized_ = IsZoomed(hwnd) != FALSE;
    if (normal_maximized_) ShowWindow(hwnd, SW_RESTORE);
    mini_mode_ = true;
    HMONITOR monitor = MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
    double scale = FlutterDesktopGetDpiForMonitor(monitor) / 96.0;
    if (scale <= 0) scale = 1.0;
    int width = static_cast<int>(480 * scale);
    int height = static_cast<int>(180 * scale);
    SetWindowPos(hwnd, HWND_TOPMOST, normal_rect_.left, normal_rect_.top, width,
                 height, SWP_SHOWWINDOW);
  } else if (!enabled && mini_mode_) {
    mini_mode_ = false;
    SetWindowPos(hwnd, HWND_NOTOPMOST, normal_rect_.left, normal_rect_.top,
                 normal_rect_.right - normal_rect_.left,
                 normal_rect_.bottom - normal_rect_.top, SWP_SHOWWINDOW);
    if (normal_maximized_) ShowWindow(hwnd, SW_MAXIMIZE);
  }
}

void FlutterWindow::RegisterMediaKeys() {
  HWND hwnd = GetHandle();
  if (!hwnd || media_keys_hwnd_) return;
  // Register all keys together, or none. A partial grab would take some media
  // keys from other players while leaving the app unable to answer them all.
  if (!RegisterHotKey(hwnd, kHotkeyPlayPause, MOD_NOREPEAT,
                       VK_MEDIA_PLAY_PAUSE) ||
      !RegisterHotKey(hwnd, kHotkeyNext, MOD_NOREPEAT,
                      VK_MEDIA_NEXT_TRACK) ||
      !RegisterHotKey(hwnd, kHotkeyPrevious, MOD_NOREPEAT,
                      VK_MEDIA_PREV_TRACK) ||
      !RegisterHotKey(hwnd, kHotkeyStop, MOD_NOREPEAT, VK_MEDIA_STOP)) {
    UnregisterHotKey(hwnd, kHotkeyPlayPause);
    UnregisterHotKey(hwnd, kHotkeyNext);
    UnregisterHotKey(hwnd, kHotkeyPrevious);
    UnregisterHotKey(hwnd, kHotkeyStop);
    return;
  }
  media_keys_hwnd_ = hwnd;
}

void FlutterWindow::UnregisterMediaKeys() {
  if (!media_keys_hwnd_) return;
  UnregisterHotKey(media_keys_hwnd_, kHotkeyPlayPause);
  UnregisterHotKey(media_keys_hwnd_, kHotkeyNext);
  UnregisterHotKey(media_keys_hwnd_, kHotkeyPrevious);
  UnregisterHotKey(media_keys_hwnd_, kHotkeyStop);
  media_keys_hwnd_ = nullptr;
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
    case WM_HOTKEY:
      if (media_channel_) {
        switch (wparam) {
          case kHotkeyPlayPause:
            media_channel_->InvokeMethod(
                "playPause", std::make_unique<flutter::EncodableValue>());
            break;
          case kHotkeyNext:
            media_channel_->InvokeMethod(
                "next", std::make_unique<flutter::EncodableValue>());
            break;
          case kHotkeyPrevious:
            media_channel_->InvokeMethod(
                "previous", std::make_unique<flutter::EncodableValue>());
            break;
          case kHotkeyStop:
            media_channel_->InvokeMethod(
                "stop", std::make_unique<flutter::EncodableValue>());
            break;
        }
      }
      return 0;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}

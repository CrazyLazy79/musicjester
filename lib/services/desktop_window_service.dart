import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:gyawun/services/media_player.dart';

/// Controls native desktop window features on Linux and Windows.
class DesktopWindowService {
  DesktopWindowService({
    MethodChannel? windowChannel,
    MethodChannel? mediaKeysChannel,
    bool? supported,
  }) : _windowChannel = windowChannel ?? windowMethodChannel,
       _mediaKeysChannel = mediaKeysChannel ?? mediaKeysMethodChannel,
       _supported = supported;

  static const String windowChannelName = 'app.musicjester/window';
  static const String mediaKeysChannelName = 'app.musicjester/media_keys';
  static const MethodChannel windowMethodChannel = MethodChannel(
    windowChannelName,
  );
  static const MethodChannel mediaKeysMethodChannel = MethodChannel(
    mediaKeysChannelName,
  );

  static final DesktopWindowService instance = DesktopWindowService();

  final MethodChannel _windowChannel;
  final MethodChannel _mediaKeysChannel;
  final bool? _supported;

  /// True while the compact window mode is active.
  final ValueNotifier<bool> miniMode = ValueNotifier(false);

  bool get supported =>
      _supported ?? (!kIsWeb && (Platform.isLinux || Platform.isWindows));

  /// Registers handlers for calls from the native window runner.
  void init({MediaPlayer? player}) {
    if (!supported) return;
    _windowChannel.setMethodCallHandler((call) async {
      if (call.method == 'miniModeChanged') {
        miniMode.value = call.arguments == true;
      } else if (call.method == 'toggleMiniMode') {
        await toggleMiniMode();
      }
      return null;
    });
    if (_supported == true || (!kIsWeb && Platform.isWindows)) {
      _mediaKeysChannel.setMethodCallHandler((call) async {
        await handleMediaKey(call.method, player);
        return null;
      });
    }
  }

  /// Sends a desktop media key action to the player.
  Future<void> handleMediaKey(String method, MediaPlayer? player) async {
    if (player == null) return;
    final audio = player.player;
    switch (method) {
      case 'playPause':
        if (audio.playing) {
          await audio.pause();
        } else {
          await audio.play();
        }
        break;
      case 'next':
        if (audio.hasNext) await audio.seekToNext();
        break;
      case 'previous':
        await audio.seekToPrevious();
        break;
      case 'stop':
        await player.stop();
        break;
    }
  }

  /// Turns the compact window mode on or off. No-op on mobile platforms.
  Future<bool> setMiniMode(bool enabled) async {
    if (!supported) return false;
    try {
      final result = await _windowChannel.invokeMethod<bool>(
        'setMiniMode',
        enabled,
      );
      final value = result ?? enabled;
      miniMode.value = value;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> toggleMiniMode() => setMiniMode(!miniMode.value);
}

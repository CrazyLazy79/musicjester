import 'dart:async';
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
  MediaPlayer? _player;
  bool _mediaKeysEnabled = false;

  bool get _usesMediaKeys =>
      _supported == true || (!kIsWeb && Platform.isWindows);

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
    if (_usesMediaKeys) {
      _mediaKeysChannel.setMethodCallHandler((call) async {
        await handleMediaKey(call.method, player);
        return null;
      });
      _player?.removeListener(_syncMediaKeys);
      _player?.buttonState.removeListener(_syncMediaKeys);
      _player = player;
      _mediaKeysEnabled = false;
      if (player != null) {
        player.addListener(_syncMediaKeys);
        player.buttonState.addListener(_syncMediaKeys);
        _syncMediaKeys();
      }
    }
  }

  /// Claim the global media keys only while this app has an active queue.
  /// Idle and stopped apps leave the keys for other players.
  void _syncMediaKeys() {
    final player = _player;
    if (player == null || !_usesMediaKeys) return;
    final enabled = player.player.sequence.isNotEmpty;
    if (enabled == _mediaKeysEnabled) return;
    _mediaKeysEnabled = enabled;
    unawaited(_setMediaKeysEnabled(enabled));
  }

  Future<void> _setMediaKeysEnabled(bool enabled) async {
    try {
      final registered = await _windowChannel.invokeMethod<bool>(
        'setMediaKeysEnabled',
        enabled,
      );
      if (registered == false && enabled) {
        _mediaKeysEnabled = false;
      }
    } catch (_) {
      if (enabled) _mediaKeysEnabled = false;
    }
  }

  /// Sends a desktop media key action to the player.
  Future<void> handleMediaKey(String method, MediaPlayer? player) async {
    if (player == null) return;
    switch (method) {
      case 'playPause':
        await player.togglePlayPause();
        break;
      case 'next':
        final audio = player.player;
        if (audio.hasNext) await audio.seekToNext();
        break;
      case 'previous':
        await player.player.seekToPrevious();
        break;
      case 'stop':
        await player.stop();
        break;
    }
    _syncMediaKeys();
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

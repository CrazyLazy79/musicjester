import 'dart:io';

import 'package:flutter/services.dart';
import 'package:gyawun/services/media_player.dart';

/// Sends the current song and playback state to the Android home widget.
class AndroidWidgetService {
  static const _channel = MethodChannel('app.musicjester/widget');
  static bool _attached = false;

  static void attach(MediaPlayer player) {
    if (!Platform.isAndroid || _attached) return;
    _attached = true;

    _channel.setMethodCallHandler((call) async {
      if (call.method != 'control') return null;
      final audioPlayer = player.player;
      try {
        switch (call.arguments) {
          case 'toggle':
            if (audioPlayer.playing) {
              await audioPlayer.pause();
            } else {
              await audioPlayer.play();
            }
            break;
          case 'previous':
            await audioPlayer.seekToPrevious();
            break;
          case 'next':
            if (audioPlayer.hasNext) await audioPlayer.seekToNext();
            break;
        }
      } catch (_) {
        // The player may be closing when a widget tap arrives.
      }
      return null;
    });

    void sync() {
      final song = player.currentSongNotifier.value;
      final playing = player.buttonState.value == ButtonState.playing;
      final title = song?.title.trim();
      final artist = song?.artist?.trim();
      _channel
          .invokeMethod<void>('update', {
            // Null lets Android show its localized default widget text.
            'title': title == null || title.isEmpty ? null : title,
            'subtitle': artist == null || artist.isEmpty ? null : artist,
            'playing': playing,
          })
          .catchError((_) {});
    }

    player.currentSongNotifier.addListener(sync);
    player.buttonState.addListener(sync);
    sync();
  }
}

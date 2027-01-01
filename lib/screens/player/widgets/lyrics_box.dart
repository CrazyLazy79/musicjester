import 'package:flutter/material.dart';
import 'package:flutter_lyric/flutter_lyric.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/services/lyrics.dart';
import 'package:gyawun/services/lyrics_timing.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/screens/player/widgets/lyrics_offset_control.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class ProgressSource implements LyricProgressSource {
  @override
  Duration get position =>
      GetIt.I<MediaPlayer>().progressBarState.value.current;

  @override
  bool get isAdvancing => GetIt.I<MediaPlayer>().player.playing;

  @override
  Stream<void> get changes => GetIt.I<MediaPlayer>().player.positionStream;
}

/// Synced lyrics view. A tap on a lyric line seeks to that line.
class SyncedLyricsView extends StatelessWidget {
  const SyncedLyricsView({
    required this.controller,
    required this.onSeek,
    super.key,
  });

  final LyricController controller;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    return LyricView(
      controller: controller,
      preset: syncedLyricsPreset,
      onLineTap: (details) => onSeek(details.seekPosition),
    );
  }
}

class LyricsBox extends StatefulWidget {
  const LyricsBox({required this.currentSong, required this.size, super.key});
  final MediaItem currentSong;
  final Size size;

  @override
  State<LyricsBox> createState() => _LyricsBoxState();
}

class _LyricsBoxState extends State<LyricsBox> {
  late LyricController controller;
  Future<Map>? _fetchLyricsFuture;
  bool _lyricsLoaded = false;
  int _offsetMs = 0;
  int _requestId = 0;

  SettingsManager? get _settings => GetIt.I.isRegistered<SettingsManager>()
      ? GetIt.I<SettingsManager>()
      : null;

  @override
  void initState() {
    super.initState();
    _offsetMs = _settings?.lyricsOffsetFor(widget.currentSong.id) ?? 0;
    controller = LyricController(
      progressSource: ProgressSource(),
      timeOffset: Duration(milliseconds: _offsetMs),
    );
    _initFetchLyrics();

    _initWakelock();
  }

  void _initFetchLyrics() {
    final player = GetIt.I<MediaPlayer>();
    player.progressBarState.removeListener(_progressListener);
    controller.clear();
    _fetchLyricsFuture = null;
    _requestId++;

    if (player.progressBarState.value.total.inSeconds > 0) {
      _fetchLyrics();
    } else {
      player.progressBarState.addListener(_progressListener);
    }
  }

  void _progressListener() {
    if (GetIt.I<MediaPlayer>().progressBarState.value.total.inSeconds > 0) {
      _fetchLyrics();
      GetIt.I<MediaPlayer>().progressBarState.removeListener(_progressListener);
    }
  }

  void _initWakelock() {
    GetIt.I<MediaPlayer>().buttonState.addListener(_updateWakelock);
  }

  void _updateWakelock() {
    if (!mounted) return;
    final isPlaying =
        GetIt.I<MediaPlayer>().buttonState.value == ButtonState.playing;
    if (isPlaying && _lyricsLoaded) {
      WakelockPlus.enable();
    } else {
      WakelockPlus.disable();
    }
  }

  @override
  void didUpdateWidget(covariant LyricsBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentSong != oldWidget.currentSong) {
      _offsetMs = _settings?.lyricsOffsetFor(widget.currentSong.id) ?? 0;
      controller.timeOffset = Duration(milliseconds: _offsetMs);
      _lyricsLoaded = false;
      _updateWakelock();
      _initFetchLyrics();
    }
  }

  void _fetchLyrics() {
    if (!mounted) return;
    final settings = context.read<SettingsManager>();
    final duration = GetIt.I<MediaPlayer>().progressBarState.value.total;
    final requestId = ++_requestId;
    final future = GetIt.I<Lyrics>().getLyrics(
      videoId: widget.currentSong.id,
      title: widget.currentSong.title,
      artist: widget.currentSong.artist,
      album: widget.currentSong.album,
      durationInSeconds: duration.inSeconds,
      translation: settings.translateLyrics ? settings.language['value'] : null,
    );
    setState(() {
      _fetchLyricsFuture = future;
      _lyricsLoaded = false;
    });
    _updateWakelock();
    controller.clear();
    future
        .then((lyrics) {
          if (!mounted || requestId != _requestId) return;
          _loadSyncedLyrics(lyrics);
          _lyricsLoaded =
              lyrics['syncedLyrics'] != null || lyrics['plainLyrics'] != null;
          _updateWakelock();
        })
        .catchError((_) {
          if (!mounted || requestId != _requestId) return;
          controller.clear();
          _lyricsLoaded = false;
          _updateWakelock();
        });
  }

  void _loadSyncedLyrics(Map lyrics) {
    final synced = lyrics['syncedLyrics'];
    if (synced is! String || synced.trim().isEmpty) {
      controller.clear();
      return;
    }
    final translation = lyrics['transLyrics'];
    controller.load(
      synced,
      translation: translation is String && translation.trim().isNotEmpty
          ? translation
          : null,
    );
  }

  void _setOffset(int value) {
    final offset = normalizeLyricsOffsetMs(value);
    _settings?.setLyricsOffset(widget.currentSong.id, offset);
    if (mounted) {
      setState(() {
        _offsetMs = offset;
      });
    }
    controller.timeOffset = Duration(milliseconds: offset);
  }

  void _seekToLine(Duration position) {
    GetIt.I<MediaPlayer>().player.seek(position);
  }

  @override
  void dispose() {
    GetIt.I<MediaPlayer>().progressBarState.removeListener(_progressListener);
    GetIt.I<MediaPlayer>().buttonState.removeListener(_updateWakelock);
    controller.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ValueListenableBuilder(
          valueListenable: GetIt.I<MediaPlayer>().progressBarState,
          builder: (context, progress, child) {
            return progress.total.inSeconds > 0 && _fetchLyricsFuture != null
                ? FutureBuilder(
                    future: _fetchLyricsFuture,
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        if (snapshot.data == null) {
                          return Text(l10n.No_Lyrics);
                        }
                        if (snapshot.data!['success'] == false) {
                          return Text(
                            snapshot.data!['offline'] == true
                                ? l10n.No_Saved_Lyrics_Offline
                                : l10n.No_Lyrics,
                          );
                        }
                        final lyrics = snapshot.data!;
                        if (controller.document != null) {
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Expanded(
                                child: SyncedLyricsView(
                                  controller: controller,
                                  onSeek: _seekToLine,
                                ),
                              ),
                              LyricsOffsetControl(
                                offsetMs: _offsetMs,
                                onChanged: _setOffset,
                              ),
                            ],
                          );
                        }
                        return SingleChildScrollView(
                          child: Center(
                            child: Text(
                              lyrics['plainLyrics'] ?? l10n.No_Lyrics,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return Text(l10n.No_Lyrics);
                      }
                      return const ExpressiveLoadingIndicator();
                    },
                  )
                : const ExpressiveLoadingIndicator();
          },
        ),
      ),
    );
  }
}

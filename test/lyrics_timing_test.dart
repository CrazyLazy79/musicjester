import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lyric/flutter_lyric.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/screens/player/widgets/lyrics_box.dart';
import 'package:gyawun/screens/player/widgets/lyrics_offset_control.dart';
import 'package:gyawun/services/lyrics_timing.dart';

class _FakeSource implements LyricProgressSource {
  _FakeSource(this.position);

  final StreamController<void> _changes = StreamController<void>.broadcast(
    sync: true,
  );

  @override
  Duration position;

  @override
  bool isAdvancing = false;

  @override
  Stream<void> get changes => _changes.stream;

  void emit() => _changes.add(null);
}

void main() {
  group('lyrics offset helpers', () {
    test('normalizes to steps and clamps to the allowed range', () {
      expect(normalizeLyricsOffsetMs(0), 0);
      expect(normalizeLyricsOffsetMs(260), 500);
      expect(normalizeLyricsOffsetMs(-260), -500);
      expect(normalizeLyricsOffsetMs(60000), maxLyricsOffsetMs);
      expect(normalizeLyricsOffsetMs(-60000), minLyricsOffsetMs);
      expect(normalizeLyricsOffsetMs(double.nan), 0);
      expect(normalizeLyricsOffsetMs(double.infinity), 0);
      expect(normalizeLyricsOffsetMs(1e308), maxLyricsOffsetMs);
      expect(normalizeLyricsOffsetMs(-1e308), minLyricsOffsetMs);
      expect(normalizeLyricsOffsetMs(9223372036854775807), maxLyricsOffsetMs);
    });

    test('adjusts by half a second per step', () {
      expect(adjustLyricsOffsetMs(0, 1), 500);
      expect(adjustLyricsOffsetMs(0, -1), -500);
      expect(adjustLyricsOffsetMs(9500, 4), maxLyricsOffsetMs);
      expect(adjustLyricsOffsetMs(-9500, -4), minLyricsOffsetMs);
    });

    test('formats the offset for the control', () {
      expect(formatLyricsOffset(0), '0.0 s');
      expect(formatLyricsOffset(500), '+0.5 s');
      expect(formatLyricsOffset(2000), '+2.0 s');
      expect(formatLyricsOffset(-1500), '-1.5 s');
    });

    test('cleans the saved per-song offset map', () {
      final offsets = normalizeLyricsOffsets({
        'song-a': 1000,
        'song-b': -250,
        'zero': 0,
        'broken': 'fast',
        'nan': double.nan,
        'inf': double.infinity,
        '': 500,
        7: 500,
      });
      expect(offsets, {'song-a': 1000, 'song-b': -500});
      expect(normalizeLyricsOffsets(null), isEmpty);
      expect(normalizeLyricsOffsets('bad'), isEmpty);
    });
  });

  group('synced lyrics highlight', () {
    const lrc =
        '[00:00.00]First line\n'
        '[00:05.00]Second line\n'
        '[00:10.00]Third line';

    test('selects the active line from the playback position', () {
      final source = _FakeSource(const Duration(seconds: 6));
      final controller = LyricController(progressSource: source);
      controller.load(lrc);

      expect(controller.activeLineIndex, 1);
      expect(controller.activeLine?.text, 'Second line');

      source.position = const Duration(seconds: 11);
      source.emit();
      expect(controller.activeLineIndex, 2);
      controller.dispose();
    });

    test('moves the active line when the timing offset changes', () {
      final source = _FakeSource(const Duration(seconds: 6));
      final controller = LyricController(progressSource: source);
      controller.load(lrc);

      // At 6 s the second line is active.
      expect(controller.activeLineIndex, 1);

      // Minus offset (lyrics later): 6 - 2 = 4 s, so the first line is active.
      controller.timeOffset = const Duration(seconds: -2);
      expect(controller.activeLineIndex, 0);

      // Plus offset (lyrics earlier): 6 + 5 = 11 s, so the third line is active.
      controller.timeOffset = const Duration(seconds: 5);
      expect(controller.activeLineIndex, 2);

      // Back to zero restores the second line.
      controller.timeOffset = Duration.zero;
      expect(controller.activeLineIndex, 1);
      controller.dispose();
    });

    test('uses a bright active style that differs from other lines', () {
      expect(syncedLyricsPreset.activeTextStyle.color, const Color(0xFFFFFFFF));
      expect(syncedLyricsPreset.activeTextStyle.fontWeight, FontWeight.w800);
      expect(
        syncedLyricsPreset.activeTextStyle.color,
        isNot(syncedLyricsPreset.textStyle.color),
      );
      expect(
        syncedLyricsPreset.activeTextStyle.fontWeight,
        isNot(syncedLyricsPreset.textStyle.fontWeight),
      );
    });
  });

  group('SyncedLyricsView', () {
    testWidgets('tapping a lyric line seeks to its line time', (tester) async {
      final controller = LyricController();
      controller.load(
        '[00:00.00]First line\n'
        '[00:05.00]Second line\n'
        '[00:10.00]Third line',
      );
      // A positive offset shows the lyrics earlier, so line 2 at 5 s is
      // reached by seeking to 4 s.
      controller.timeOffset = const Duration(seconds: 1);
      final seeked = <Duration>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 500,
              child: SyncedLyricsView(
                controller: controller,
                onSeek: seeked.add,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      final view = tester.widget<LyricView>(find.byType(LyricView));
      expect(view.onLineTap, isNotNull);
      final line = controller.document!.lines[1];
      final details = LyricLineDetails(
        viewId: 'test',
        index: 1,
        line: line,
        seekPosition: line.start - controller.timeOffset,
      );
      view.onLineTap!(details);
      expect(seeked, [const Duration(seconds: 4)]);
      controller.dispose();
    });
  });

  group('LyricsOffsetControl', () {
    Widget wrap({required int offsetMs, required ValueChanged<int> onChanged}) {
      return MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: StatefulBuilder(
            builder: (context, setState) {
              return LyricsOffsetControl(
                offsetMs: offsetMs,
                onChanged: (value) {
                  onChanged(value);
                  setState(() => offsetMs = value);
                },
              );
            },
          ),
        ),
      );
    }

    testWidgets('plus and minus change the offset by 0.5 seconds', (
      tester,
    ) async {
      var offset = 0;
      await tester.pumpWidget(
        wrap(offsetMs: offset, onChanged: (value) => offset = value),
      );
      expect(find.text('Lyrics 0.0 s'), findsOneWidget);

      await tester.tap(find.byTooltip('Lyrics earlier'));
      await tester.pump();
      expect(offset, 500);
      expect(find.text('Lyrics +0.5 s'), findsOneWidget);

      await tester.tap(find.byTooltip('Lyrics later'));
      await tester.pump();
      await tester.tap(find.byTooltip('Lyrics later'));
      await tester.pump();
      expect(offset, -500);
      expect(find.text('Lyrics -0.5 s'), findsOneWidget);
    });

    testWidgets('tapping the value resets the offset to zero', (tester) async {
      var offset = 1000;
      await tester.pumpWidget(
        wrap(offsetMs: offset, onChanged: (value) => offset = value),
      );
      expect(find.text('Lyrics +1.0 s'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('lyrics-offset-reset')));
      await tester.pump();
      expect(offset, 0);
      expect(find.text('Lyrics 0.0 s'), findsOneWidget);
    });

    testWidgets('buttons stop at the minimum and maximum offset', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(offsetMs: maxLyricsOffsetMs, onChanged: (_) {}),
      );
      final plus = tester.widget<IconButton>(
        find.byKey(const ValueKey('lyrics-offset-earlier')),
      );
      expect(plus.onPressed, isNull);

      await tester.pumpWidget(
        wrap(offsetMs: minLyricsOffsetMs, onChanged: (_) {}),
      );
      final minus = tester.widget<IconButton>(
        find.byKey(const ValueKey('lyrics-offset-later')),
      );
      expect(minus.onPressed, isNull);
    });
  });
}

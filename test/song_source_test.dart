import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/utils/song_source.dart';

void main() {
  group('Song source detection', () {
    test('reads the source from song flags', () {
      expect(songSourceOf(null), SongSource.youtube);
      expect(songSourceOf({}), SongSource.youtube);
      expect(songSourceOf({'videoId': 'abc'}), SongSource.youtube);
      expect(songSourceOf({'radio': true}), SongSource.radio);
      expect(songSourceOf({'local': true}), SongSource.local);
      expect(songSourceOf({'remote': true}), SongSource.remote);
      expect(
        songSourceOf({'remote': true, 'online': 'audius'}),
        SongSource.online,
      );
    });

    test('treats a false or missing flag as YouTube', () {
      expect(
        songSourceOf({'radio': false, 'local': false, 'remote': false}),
        SongSource.youtube,
      );
      expect(songSourceOf({'radio': 'true'}), SongSource.youtube);
    });
  });

  group('Song capabilities', () {
    test('YouTube songs support every feature', () {
      const source = SongSource.youtube;
      expect(source.isYoutube, true);
      expect(source.supportsFavourites, true);
      expect(source.supportsDownload, true);
      expect(source.supportsVlc, true);
      expect(source.supportsShare, true);
      expect(source.supportsPlayerOptions, true);
      expect(source.countsPlayStats, true);
      expect(source.savesPlaybackQueue, true);
      expect(source.savesHistory, true);
      expect(source.supportsAutofetch, true);
      expect(source.supportsScrobbling, true);
    });

    test('radio streams skip library actions, history and scrobbling', () {
      const source = SongSource.radio;
      expect(source.isRadio, true);
      expect(source.supportsFavourites, false);
      expect(source.supportsDownload, false);
      expect(source.supportsVlc, false);
      expect(source.supportsShare, false);
      expect(source.supportsPlayerOptions, true);
      expect(source.countsPlayStats, false);
      expect(source.savesPlaybackQueue, false);
      expect(source.savesHistory, false);
      expect(source.supportsAutofetch, false);
      expect(source.supportsScrobbling, false);
    });

    test(
      'local, remote and online songs save queues but hide library actions',
      () {
        for (final source in [
          SongSource.local,
          SongSource.remote,
          SongSource.online,
        ]) {
          expect(source.supportsFavourites, false);
          expect(source.supportsDownload, false);
          expect(source.supportsVlc, false);
          expect(source.supportsShare, false);
          expect(source.supportsPlayerOptions, false);
          expect(source.countsPlayStats, false);
          expect(source.savesPlaybackQueue, true);
          expect(source.savesHistory, false);
          expect(source.supportsAutofetch, false);
          expect(source.supportsScrobbling, true);
        }
        expect(SongSource.local.isLocal, true);
        expect(SongSource.remote.isRemote, true);
        expect(SongSource.online.isOnline, true);
        expect(SongSource.online.isRemote, false);
      },
    );
  });
}

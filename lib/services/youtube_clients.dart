import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// Apple Vision Pro client.
///
/// YouTube still serves stream URLs to this client without a PO token.
/// The androidVr and ios clients now fail with a bot check or a 403 error.
const YoutubeApiClient visionOsClient = YoutubeApiClient(
  {
    'context': {
      'client': {
        'clientName': 'VISIONOS',
        'clientVersion': '1.02',
        'deviceMake': 'Apple',
        'deviceModel': 'RealityDevice17,1',
        'osName': 'visionOS',
        'osVersion': '26.5.23O471',
        'userAgent':
            'Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) '
            'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 '
            'Safari/605.1.15',
        'hl': 'en',
        'timeZone': 'UTC',
        'utcOffsetMinutes': 0,
      },
    },
  },
  'https://www.youtube.com/youtubei/v1/player?prettyPrint=false',
);

/// Resolves the stream manifest of [videoId] for audio playback.
///
/// The library loops over every client it gets and merges the results. That
/// doubles the wait, and the android client often fails with a 403. Use the
/// visionOS client alone, and try the android client only if it fails.
Future<StreamManifest> getAudioManifest(
  YoutubeExplode ytExplode,
  String videoId,
) async {
  try {
    return await ytExplode.videos.streams.getManifest(
      videoId,
      requireWatchPage: true,
      ytClients: const [visionOsClient],
    );
  } catch (_) {
    return ytExplode.videos.streams.getManifest(
      videoId,
      requireWatchPage: true,
      ytClients: const [YoutubeApiClient.androidSdkless],
    );
  }
}

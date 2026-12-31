import 'package:yt_music/client.dart';
import 'package:yt_music/helpers.dart';
import 'package:yt_music/yt_music.dart';

/// Builds a YouTube client config. Empty values let the app start without
/// network. A later Home load fills the missing client values.
YTConfig buildYTConfig({
  required String language,
  required String location,
  String? visitorData,
  String? apiKey,
  String? clientName,
  String? clientVersion,
}) => YTConfig(
  visitorData: visitorData ?? '',
  language: language,
  location: location,
  apiKey: apiKey ?? '',
  clientName: clientName ?? 'WEB_REMIX',
  clientVersion: clientVersion ?? '',
);

/// True when the config has every value needed for YouTube requests.
bool hasCompleteYTMusicConfig(YTConfig config) =>
    config.apiKey.isNotEmpty &&
    config.visitorData.isNotEmpty &&
    config.clientName.isNotEmpty &&
    config.clientVersion.isNotEmpty;

/// Changes the YouTube content country, language or visitor for new requests.
/// The yt_music updateConfig method changes only the stored config, not the
/// request context, headers or API key parameter, so update them here.
void updateYTMusicConfig(
  YTMusic ytMusic, {
  String? language,
  String? location,
  String? visitorData,
  String? apiKey,
  String? clientName,
  String? clientVersion,
}) {
  ytMusic.updateConfig(
    language: language,
    location: location,
    visitorData: visitorData,
    apiKey: apiKey,
    clientName: clientName,
    clientVersion: clientVersion,
  );
  final config = ytMusic.config;
  ytMusic.context = initializeContext(
    language: config.language,
    location: config.location,
    clientName: config.clientName,
    clientVersion: config.clientVersion,
  );
  ytMusic.headers['X-Goog-Visitor-Id'] = config.visitorData;
  YTClient.ytmParams = '?alt=json&key=${config.apiKey}';
}

/// Loads the YouTube client values after a start without network.
/// Returns the applied config, or null when it is not needed or not available.
Future<YTConfig?> refreshMissingYTMusicConfig(
  YTMusic ytMusic, {
  required String language,
  required String location,
}) async {
  if (hasCompleteYTMusicConfig(ytMusic.config)) return null;
  YTConfig? config;
  try {
    config = await YTClient.getConfig();
  } catch (_) {
    return null;
  }
  if (config == null || !hasCompleteYTMusicConfig(config)) return null;
  updateYTMusicConfig(
    ytMusic,
    language: language,
    location: location,
    visitorData: config.visitorData,
    apiKey: config.apiKey,
    clientName: config.clientName,
    clientVersion: config.clientVersion,
  );
  return ytMusic.config;
}

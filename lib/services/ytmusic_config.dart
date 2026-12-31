import 'package:yt_music/helpers.dart';
import 'package:yt_music/ytmusic.dart';

/// Changes the YouTube content country, language or visitor for new requests.
/// The yt_music updateConfig method changes only the stored config, not the
/// request context or headers, so update them here.
void updateYTMusicConfig(
  YTMusic ytMusic, {
  String? language,
  String? location,
  String? visitorData,
}) {
  ytMusic.updateConfig(
    language: language,
    location: location,
    visitorData: visitorData,
  );
  final config = ytMusic.config;
  ytMusic.context = initializeContext(
    language: config.language,
    location: config.location,
    clientName: config.clientName,
    clientVersion: config.clientVersion,
  );
  ytMusic.headers['X-Goog-Visitor-Id'] = config.visitorData;
}

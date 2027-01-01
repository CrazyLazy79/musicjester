import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:yt_music/client.dart';
import 'package:yt_music/ytmusic.dart';

import 'package:gyawun/services/country_data.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/services/ytmusic_config.dart';

part 'ytmusic_state.dart';

class YTMusicCubit extends Cubit<YTMusicState> {
  late final SettingsManager _settingsManager;
  late final YTMusic _ytmusic;
  late final VoidCallback _settingsListener;

  List<Map<String, String>> get locations => _settingsManager.locations;
  List<Map<String, String>> get languages => _settingsManager.languages;
  List<AudioQuality> get audioQualities => _settingsManager.audioQualities;

  YTMusicCubit()
    : super(
        YTMusicState(
          location: GetIt.I<SettingsManager>().location,
          language: GetIt.I<SettingsManager>().language,
          autoDetectCountry: GetIt.I<SettingsManager>().autoDetectCountry,
          countryMusicFirst: GetIt.I<SettingsManager>().countryMusicFirst,
          autofetchSongs: GetIt.I<SettingsManager>().autofetchSongs,
          streamingQuality: GetIt.I<SettingsManager>().streamingQuality,
          downloadQuality: GetIt.I<SettingsManager>().downloadQuality,
          translateLyrics: GetIt.I<SettingsManager>().translateLyrics,
          personalisedContent: GetIt.I<SettingsManager>().personalisedContent,
          visitorId: GetIt.I<SettingsManager>().visitorId ?? '',
        ),
      ) {
    _settingsManager = GetIt.I<SettingsManager>();
    _ytmusic = GetIt.I<YTMusic>();
    _settingsListener = _emit;

    _settingsManager.addListener(_settingsListener);
  }

  void _emit() {
    if (isClosed) return;

    emit(
      state.copyWith(
        location: _settingsManager.location,
        language: _settingsManager.language,
        autoDetectCountry: _settingsManager.autoDetectCountry,
        countryMusicFirst: _settingsManager.countryMusicFirst,
        autofetchSongs: _settingsManager.autofetchSongs,
        streamingQuality: _settingsManager.streamingQuality,
        downloadQuality: _settingsManager.downloadQuality,
        translateLyrics: _settingsManager.translateLyrics,
        personalisedContent: _settingsManager.personalisedContent,
        visitorId: _settingsManager.visitorId,
      ),
    );
  }

  void setLocation(Map<String, String> location) {
    // Update YTMusic first so listeners that reload Home see the new country.
    updateYTMusicConfig(_ytmusic, location: location['value']);
    _settingsManager.location = location;
  }

  void setAutoDetectCountry(bool value) {
    final detected = value ? detectCountryFromDevice() : null;
    if (detected != null) {
      updateYTMusicConfig(_ytmusic, location: detected['value']);
    }
    _settingsManager.autoDetectCountry = value;
  }

  void setCountryMusicFirst(bool value) {
    _settingsManager.countryMusicFirst = value;
  }

  void setLanguage(Map<String, String> language) {
    updateYTMusicConfig(_ytmusic, language: language['value']);
    _settingsManager.language = language;
  }

  void setAutofetchSongs(bool value) {
    _settingsManager.autofetchSongs = value;
  }

  void setStreamingQuality(AudioQuality quality) {
    _settingsManager.streamingQuality = quality;
  }

  void setDownloadQuality(AudioQuality quality) {
    _settingsManager.downloadQuality = quality;
  }

  Future<void> setTranslateLyrics(bool value) async {
    _settingsManager.translateLyrics = value;
  }

  Future<void> setPersonalisedContent(bool value) async {
    _settingsManager.personalisedContent = value;
    final config = await YTClient.getConfig();
    if (config != null) {
      updateYTMusicConfig(_ytmusic, visitorData: config.visitorData);
      _settingsManager.visitorId = config.visitorData;
    }
  }

  Future<void> setVisitorId(String id) async {
    updateYTMusicConfig(_ytmusic, visitorData: id);
    _settingsManager.visitorId = id;
  }

  Future<void> resetVisitorId() async {
    final config = await YTClient.getConfig();
    if (config != null) {
      updateYTMusicConfig(_ytmusic, visitorData: config.visitorData);
      _settingsManager.visitorId = config.visitorData;
    }
  }

  @override
  Future<void> close() {
    _settingsManager.removeListener(_settingsListener);
    return super.close();
  }
}

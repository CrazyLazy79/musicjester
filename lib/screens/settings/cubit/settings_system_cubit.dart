import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../services/app_logger.dart';

part 'settings_system_state.dart';

class SettingsSystemCubit extends Cubit<SettingsSystemState> {
  SettingsSystemCubit() : super(const SettingsSystemInitial());

  Future<void> load() async {
    if (isClosed) return;
    if (!Platform.isAndroid) {
      emit(const SettingsSystemLoaded(isBatteryOptimizationDisabled: null));
      return;
    }

    try {
      final granted = await Permission.ignoreBatteryOptimizations.isGranted;
      if (isClosed) return;
      emit(SettingsSystemLoaded(isBatteryOptimizationDisabled: granted));
    } catch (e, s) {
      AppLogger.error(
        'settings',
        'Could not read battery optimisation permission',
        error: e,
        stackTrace: s,
      );
      if (isClosed) return;
      emit(const SettingsSystemLoaded(isBatteryOptimizationDisabled: null));
    }
  }

  Future<void> requestBatteryOptimizationIgnore() async {
    if (!Platform.isAndroid || isClosed) return;

    try {
      await Permission.ignoreBatteryOptimizations.request();
    } catch (e, s) {
      AppLogger.error(
        'settings',
        'Could not request battery optimisation permission',
        error: e,
        stackTrace: s,
      );
      return;
    }
    if (isClosed) return;
    await load();
  }
}

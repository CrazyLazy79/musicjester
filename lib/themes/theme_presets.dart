import 'package:flutter/material.dart';

/// A named app theme. Each preset changes the accent palette and the dark card
/// and surface colors. AMOLED Black keeps the main background black and uses
/// the preset card colors.
enum AppThemePreset {
  jester(
    seedColor: Color(0xFF1DB954),
    darkSurface: Color(0xFF121212),
    darkSurfaceLowest: Color(0xFF0A0A0A),
    darkSurfaceContainerLow: Color(0xFF121212),
    darkSurfaceContainer: Color(0xFF1E1E1E),
    darkSurfaceContainerHigh: Color(0xFF282828),
    darkSurfaceContainerHighest: Color(0xFF333333),
  ),
  midnight(
    seedColor: Color(0xFF5B8DEF),
    darkSurface: Color(0xFF0D1422),
    darkSurfaceLowest: Color(0xFF080D16),
    darkSurfaceContainerLow: Color(0xFF101A2B),
    darkSurfaceContainer: Color(0xFF152238),
    darkSurfaceContainerHigh: Color(0xFF1B2D47),
    darkSurfaceContainerHighest: Color(0xFF22385A),
  ),
  sunset(
    seedColor: Color(0xFFFF7A45),
    darkSurface: Color(0xFF1A1110),
    darkSurfaceLowest: Color(0xFF100908),
    darkSurfaceContainerLow: Color(0xFF1A1110),
    darkSurfaceContainer: Color(0xFF251815),
    darkSurfaceContainerHigh: Color(0xFF2F1E1A),
    darkSurfaceContainerHighest: Color(0xFF3A2620),
  ),
  violet(
    seedColor: Color(0xFFB388FF),
    darkSurface: Color(0xFF140F1E),
    darkSurfaceLowest: Color(0xFF0A0710),
    darkSurfaceContainerLow: Color(0xFF140F1E),
    darkSurfaceContainer: Color(0xFF1E172C),
    darkSurfaceContainerHigh: Color(0xFF281F39),
    darkSurfaceContainerHighest: Color(0xFF332847),
  ),
  rose(
    seedColor: Color(0xFFFF6393),
    darkSurface: Color(0xFF1B1015),
    darkSurfaceLowest: Color(0xFF10080B),
    darkSurfaceContainerLow: Color(0xFF1B1015),
    darkSurfaceContainer: Color(0xFF25161D),
    darkSurfaceContainerHigh: Color(0xFF301D25),
    darkSurfaceContainerHighest: Color(0xFF3B242E),
  );

  const AppThemePreset({
    required this.seedColor,
    required this.darkSurface,
    required this.darkSurfaceLowest,
    required this.darkSurfaceContainerLow,
    required this.darkSurfaceContainer,
    required this.darkSurfaceContainerHigh,
    required this.darkSurfaceContainerHighest,
  });

  final Color seedColor;
  final Color darkSurface;
  final Color darkSurfaceLowest;
  final Color darkSurfaceContainerLow;
  final Color darkSurfaceContainer;
  final Color darkSurfaceContainerHigh;
  final Color darkSurfaceContainerHighest;

  ColorScheme darkScheme({required Color primary, required bool pureBlack}) {
    return ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
    ).copyWith(
      surface: pureBlack ? Colors.black : darkSurface,
      onSurface: Colors.white,
      onSurfaceVariant: const Color(0xFFB3B3B3),
      surfaceContainerLowest: pureBlack ? Colors.black : darkSurfaceLowest,
      surfaceContainerLow: darkSurfaceContainerLow,
      surfaceContainer: darkSurfaceContainer,
      surfaceContainerHigh: darkSurfaceContainerHigh,
      surfaceContainerHighest: darkSurfaceContainerHighest,
    );
  }

  static AppThemePreset fromName(Object? name) =>
      values.asNameMap()[name] ?? jester;
}

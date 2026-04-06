import 'package:flutter/material.dart';

/// Visual preset for the reading surface. PDF pages stay un-inverted; we tune
/// chrome, typography, and overlays so raster content is preserved while text
/// UIs remain comfortable in low light.
enum ReadingThemeVariant {
  /// True black for AMOLED; highest contrast with chrome only.
  pureBlack,

  /// Neutral dark gray — balanced for long sessions.
  softDarkGray,

  /// Warm paper-like dark background for night reading.
  sepiaDark,
}

/// Immutable colors derived from [ReadingThemeVariant] plus eye-comfort tuning.
@immutable
class ReadingPalette {
  const ReadingPalette({
    required this.variant,
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.border,
    required this.pdfViewerBackground,
    required this.selection,
    required this.searchHighlight,
    required this.searchActive,
  });

  final ReadingThemeVariant variant;
  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color border;
  final Color pdfViewerBackground;
  final Color selection;
  final Color searchHighlight;
  final Color searchActive;

  /// Eye-comfort: warm amber overlay strength 0–1 applied on top of content.
  static Color eyeComfortTint(double intensity) {
    return Color.lerp(Colors.transparent, const Color(0x66FF9F43), intensity) ??
        Colors.transparent;
  }

  static ReadingPalette fromVariant(ReadingThemeVariant v) {
    switch (v) {
      case ReadingThemeVariant.pureBlack:
        return ReadingPalette(
          variant: v,
          canvas: const Color(0xFF000000),
          surface: const Color(0xFF0D0D0D),
          surfaceElevated: const Color(0xFF161616),
          textPrimary: const Color(0xFFE8E8ED),
          textSecondary: const Color(0xFF9A9AA5),
          accent: const Color(0xFF6C9EFF),
          border: const Color(0xFF2A2A2F),
          pdfViewerBackground: const Color(0xFF050505),
          selection: const Color(0x554A90E2),
          searchHighlight: const Color(0x5580CBC4),
          searchActive: const Color(0xCCFFCA28),
        );
      case ReadingThemeVariant.softDarkGray:
        return ReadingPalette(
          variant: v,
          canvas: const Color(0xFF1A1D21),
          surface: const Color(0xFF22262C),
          surfaceElevated: const Color(0xFF2C3138),
          textPrimary: const Color(0xFFEEF1F5),
          textSecondary: const Color(0xFFADB5BD),
          accent: const Color(0xFF7AB8FF),
          border: const Color(0xFF3D4450),
          pdfViewerBackground: const Color(0xFF121418),
          selection: const Color(0x554A90E2),
          searchHighlight: const Color(0x4466BBAA),
          searchActive: const Color(0xCCFFD54F),
        );
      case ReadingThemeVariant.sepiaDark:
        return ReadingPalette(
          variant: v,
          canvas: const Color(0xFF1F1A14),
          surface: const Color(0xFF2A241C),
          surfaceElevated: const Color(0xFF362F25),
          textPrimary: const Color(0xFFF2E6D8),
          textSecondary: const Color(0xFFC4B5A0),
          accent: const Color(0xFFE0B27A),
          border: const Color(0xFF4A4034),
          pdfViewerBackground: const Color(0xFF18140F),
          selection: const Color(0x558D6E63),
          searchHighlight: const Color(0x558BC34A),
          searchActive: const Color(0xCCFFAB40),
        );
    }
  }
}

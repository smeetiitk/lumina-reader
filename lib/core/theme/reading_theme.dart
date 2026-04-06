import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'reading_palette.dart';

/// Global reading typography and chrome; PDF bitmaps are not color-inverted.
class ReadingThemeSettings {
  const ReadingThemeSettings({
    this.variant = ReadingThemeVariant.softDarkGray,
    this.eyeComfortIntensity = 0.0,
    this.fontSize = 17,
    this.lineHeight = 1.45,
    this.focusMode = false,
    this.fullScreenReader = false,
  });

  final ReadingThemeVariant variant;
  final double eyeComfortIntensity;
  final double fontSize;
  final double lineHeight;
  final bool focusMode;
  final bool fullScreenReader;

  ReadingThemeSettings copyWith({
    ReadingThemeVariant? variant,
    double? eyeComfortIntensity,
    double? fontSize,
    double? lineHeight,
    bool? focusMode,
    bool? fullScreenReader,
  }) {
    return ReadingThemeSettings(
      variant: variant ?? this.variant,
      eyeComfortIntensity: eyeComfortIntensity ?? this.eyeComfortIntensity,
      fontSize: fontSize ?? this.fontSize,
      lineHeight: lineHeight ?? this.lineHeight,
      focusMode: focusMode ?? this.focusMode,
      fullScreenReader: fullScreenReader ?? this.fullScreenReader,
    );
  }
}

final readingThemeProvider =
    NotifierProvider<ReadingThemeNotifier, ReadingThemeSettings>(
  ReadingThemeNotifier.new,
);

class ReadingThemeNotifier extends Notifier<ReadingThemeSettings> {
  @override
  ReadingThemeSettings build() => const ReadingThemeSettings();

  void setVariant(ReadingThemeVariant v) {
    state = state.copyWith(variant: v);
  }

  void setEyeComfort(double v) {
    state = state.copyWith(eyeComfortIntensity: v.clamp(0.0, 1.0));
  }

  void setFontSize(double v) {
    state = state.copyWith(fontSize: v.clamp(12.0, 32.0));
  }

  void setLineHeight(double v) {
    state = state.copyWith(lineHeight: v.clamp(1.1, 2.2));
  }

  void toggleFocusMode() {
    state = state.copyWith(focusMode: !state.focusMode);
  }

  void toggleFullScreenReader() {
    state = state.copyWith(fullScreenReader: !state.fullScreenReader);
  }
}

final readingPaletteProvider = Provider<ReadingPalette>((ref) {
  final s = ref.watch(readingThemeProvider);
  return ReadingPalette.fromVariant(s.variant);
});

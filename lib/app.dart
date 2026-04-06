import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/reading_palette.dart';
import 'core/theme/reading_theme.dart';
import 'features/shell/presentation/reader_shell.dart';

class DocReaderApp extends ConsumerWidget {
  const DocReaderApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = ref.watch(readingPaletteProvider);

    return MaterialApp(
      title: 'Universal Reader',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(palette),
      home: const ReaderShell(),
    );
  }

  ThemeData _buildTheme(ReadingPalette p) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: p.canvas,
      colorScheme: ColorScheme.dark(
        surface: p.surface,
        primary: p.accent,
        onPrimary: Colors.white,
        onSurface: p.textPrimary,
        outline: p.border,
      ),
      dividerColor: p.border,
      iconTheme: IconThemeData(color: p.textSecondary),
      textTheme: TextTheme(
        bodyLarge: TextStyle(color: p.textPrimary),
        bodyMedium: TextStyle(color: p.textSecondary),
      ),
    );
  }
}

import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/theme/reading_palette.dart';

/// Image preview with pan/zoom; no inversion — only canvas behind uses [palette].
class ImageDocumentView extends StatelessWidget {
  const ImageDocumentView({
    super.key,
    required this.path,
    required this.palette,
  });

  final String path;
  final ReadingPalette palette;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: palette.pdfViewerBackground,
      child: InteractiveViewer(
        minScale: 0.25,
        maxScale: 6,
        child: Center(
          child: Image.file(
            File(path),
            fit: BoxFit.contain,
            errorBuilder: (context, err, st) => Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Could not load image.\n$err',
                style: TextStyle(color: palette.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

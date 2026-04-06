import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/document_format.dart';
import '../../../core/persistence/library_store_provider.dart';
import '../../../core/theme/reading_palette.dart';
import '../../reader/application/reader_notifier.dart';
import '../../reader/application/reader_state.dart';
import 'image_document_view.dart';
import 'pdf_document_view.dart';
import 'text_document_view.dart';

/// Chooses the correct engine per format and wires persisted PDF page.
class DocumentArea extends ConsumerWidget {
  const DocumentArea({
    super.key,
    required this.path,
    required this.palette,
  });

  final String path;
  final ReadingPalette palette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final err = ref.watch(readerProvider.select((s) => s.loadError));
    final primary = ref.watch(readerProvider.select((s) => s.primaryPath));
    final fmt = detectDocumentFormat(path);

    if (err != null && primary == path) {
      return _ErrorPane(message: err, palette: palette);
    }

    switch (fmt) {
      case DocumentFormat.pdf:
        final store = ref.watch(libraryStoreProvider);
        final raw = store.positions()[ReaderState.fileKeyForPath(path)];
        var initial = 1;
        if (raw is Map && raw['pdfPage'] is int) {
          initial = raw['pdfPage'] as int;
        }
        return PdfDocumentView(
          path: path,
          palette: palette,
          initialPage: initial,
        );
      case DocumentFormat.plainText:
      case DocumentFormat.docx:
      case DocumentFormat.epub:
        final text = ref.watch(readerProvider.select((s) => s.loadedPlainText));
        if (text == null || primary != path) {
          return _LoadingPane(palette: palette);
        }
        return TextDocumentView(path: path, text: text, palette: palette);
      case DocumentFormat.image:
        return ImageDocumentView(path: path, palette: palette);
      case DocumentFormat.unknown:
        return _ErrorPane(
          message:
              'Unsupported extension. Try PDF, DOCX, TXT, EPUB, or common images.',
          palette: palette,
        );
    }
  }
}

class _LoadingPane extends StatelessWidget {
  const _LoadingPane({required this.palette});

  final ReadingPalette palette;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: palette.accent),
          const SizedBox(height: 16),
          Text('Loading…', style: TextStyle(color: palette.textSecondary)),
        ],
      ),
    );
  }
}

class _ErrorPane extends StatelessWidget {
  const _ErrorPane({required this.message, required this.palette});

  final String message;
  final ReadingPalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: SelectableText(
        message,
        style: TextStyle(color: palette.textSecondary, height: 1.5),
      ),
    );
  }
}

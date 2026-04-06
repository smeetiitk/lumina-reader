import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../core/theme/reading_palette.dart';
import '../../reader/application/reader_notifier.dart';
import '../application/pdf_find_provider.dart';

/// Windows-optimized PDF surface using pdfrx (PDFium). Text search uses
/// [PdfTextSearcher]; positions are persisted via [onPageCommitted].
class PdfDocumentView extends ConsumerStatefulWidget {
  const PdfDocumentView({
    super.key,
    required this.path,
    required this.palette,
    this.initialPage = 1,
    this.onPageCommitted,
  });

  final String path;
  final ReadingPalette palette;
  final int initialPage;
  final ValueChanged<int>? onPageCommitted;

  @override
  ConsumerState<PdfDocumentView> createState() => _PdfDocumentViewState();
}

class _PdfDocumentViewState extends ConsumerState<PdfDocumentView> {
  late final PdfViewerController _viewer = PdfViewerController();
  late final PdfTextSearcher _search = PdfTextSearcher(_viewer);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(pdfFindQueryProvider, (_, q) {
      if (q.trim().isEmpty) {
        _search.resetTextSearch();
      } else {
        _search.startTextSearch(
          q,
          caseInsensitive: true,
          goToFirstMatch: true,
          searchImmediately: true,
        );
      }
    });

    return PdfViewer.file(
      widget.path,
      controller: _viewer,
      initialPageNumber: widget.initialPage,
      params: PdfViewerParams(
        backgroundColor: widget.palette.pdfViewerBackground,
        enableTextSelection: true,
        matchTextColor: widget.palette.searchHighlight.withValues(alpha: 0.9),
        activeMatchTextColor: widget.palette.searchActive,
        onPageChanged: (n) {
          if (n != null) {
            widget.onPageCommitted?.call(n);
            ref.read(readerProvider.notifier).saveReadingPosition(pdfPage: n);
          }
        },
      ),
    );
  }
}

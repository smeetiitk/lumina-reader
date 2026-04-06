import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/reading_palette.dart';
import '../../../core/theme/reading_theme.dart';
import '../../reader/application/reader_notifier.dart';
import '../../reader/application/reader_state.dart';

const int kDefaultHighlightArgb = 0xFF66BB6A;

/// Renders extracted plain text (TXT/DOCX/EPUB) with typography, find matches,
/// and stored highlights. Use continuous scroll for reliable in-text search.
class TextDocumentView extends ConsumerStatefulWidget {
  const TextDocumentView({
    super.key,
    required this.path,
    required this.text,
    required this.palette,
  });

  final String path;
  final String text;
  final ReadingPalette palette;

  @override
  ConsumerState<TextDocumentView> createState() => _TextDocumentViewState();
}

class _TextDocumentViewState extends ConsumerState<TextDocumentView> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(readingThemeProvider);
    final reader = ref.watch(readerProvider);
    final scrollMode = reader.textScrollMode;
    final key = ReaderState.fileKeyForPath(widget.path);

    final hl = reader.textHighlights.where((h) => h.fileKey == key).toList()
      ..sort((a, b) => a.start.compareTo(b.start));

    final q = reader.findQuery.trim();
    final baseStyle = TextStyle(
      color: widget.palette.textPrimary,
      fontSize: settings.fontSize,
      height: settings.lineHeight,
    );

    final spans = _buildSpans(
      text: widget.text,
      query: q,
      matchStarts: reader.textMatchStarts,
      matchIndex: reader.textMatchIndex,
      highlights: hl,
      baseStyle: baseStyle,
      palette: widget.palette,
    );

    if (scrollMode == TextScrollMode.paginated) {
      final pages = _paginate(widget.text, 3200);
      return PageView.builder(
        itemCount: pages.length,
        itemBuilder: (context, i) {
          final sub = pages[i];
          final localHl = _clipHighlights(hl, widget.text, sub, i, pages);
          final spansPage = _buildSpans(
            text: sub,
            query: q.isEmpty ? '' : '',
            matchStarts: const [],
            matchIndex: 0,
            highlights: localHl,
            baseStyle: baseStyle,
            palette: widget.palette,
          );
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
            child: SelectableText.rich(TextSpan(children: spansPage)),
          );
        },
      );
    }

    return Scrollbar(
      controller: _scroll,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
        child: SelectableText.rich(TextSpan(children: spans)),
      ),
    );
  }
}

List<TextHighlightEntry> _clipHighlights(
  List<TextHighlightEntry> hl,
  String full,
  String pageText,
  int pageIndex,
  List<String> pages,
) {
  var offset = 0;
  for (var i = 0; i < pageIndex; i++) {
    offset += pages[i].length;
  }
  final end = offset + pageText.length;
  return hl
      .where((h) => h.end > offset && h.start < end)
      .map(
        (h) => TextHighlightEntry(
          id: h.id,
          fileKey: h.fileKey,
          start: (h.start - offset).clamp(0, pageText.length),
          end: (h.end - offset).clamp(0, pageText.length),
          colorValue: h.colorValue,
          note: h.note,
        ),
      )
      .toList();
}

List<String> _paginate(String text, int maxChars) {
  if (text.length <= maxChars) return [text];
  final out = <String>[];
  final paras = text.split(RegExp(r'\n\n+'));
  final buf = StringBuffer();
  for (final p in paras) {
    final chunk = buf.isEmpty ? p : '\n\n$p';
    if (buf.length + chunk.length > maxChars && buf.isNotEmpty) {
      out.add(buf.toString());
      buf.clear();
      buf.write(p);
    } else {
      buf.write(chunk);
    }
  }
  if (buf.isNotEmpty) out.add(buf.toString());
  return out.isEmpty ? [text] : out;
}

List<InlineSpan> _buildSpans({
  required String text,
  required String query,
  required List<int> matchStarts,
  required int matchIndex,
  required List<TextHighlightEntry> highlights,
  required TextStyle baseStyle,
  required ReadingPalette palette,
}) {
  if (query.isNotEmpty && matchStarts.isNotEmpty) {
    final qLen = query.length;
    final spans = <InlineSpan>[];
    var last = 0;
    for (var i = 0; i < matchStarts.length; i++) {
      final s = matchStarts[i];
      if (s < last || s + qLen > text.length) continue;
      if (s > last) {
        spans.add(TextSpan(text: text.substring(last, s), style: baseStyle));
      }
      final active = i == matchIndex;
      spans.add(
        TextSpan(
          text: text.substring(s, s + qLen),
          style: baseStyle.copyWith(
            backgroundColor: active
                ? palette.searchActive.withValues(alpha: 0.45)
                : palette.searchHighlight.withValues(alpha: 0.35),
            fontWeight: active ? FontWeight.w700 : null,
          ),
        ),
      );
      last = s + qLen;
    }
    if (last < text.length) {
      spans.add(TextSpan(text: text.substring(last), style: baseStyle));
    }
    return spans;
  }

  if (highlights.isEmpty) {
    return [TextSpan(text: text, style: baseStyle)];
  }

  final spans = <InlineSpan>[];
  var last = 0;
  for (final h in highlights) {
    if (h.start > text.length) continue;
    final e = h.end.clamp(0, text.length);
    final s = h.start.clamp(0, text.length);
    if (s > last) {
      spans.add(TextSpan(text: text.substring(last, s), style: baseStyle));
    }
    spans.add(
      TextSpan(
        text: text.substring(s, e),
        style: baseStyle.copyWith(
          backgroundColor: Color(h.colorValue).withValues(alpha: 0.35),
        ),
      ),
    );
    last = e;
  }
  if (last < text.length) {
    spans.add(TextSpan(text: text.substring(last), style: baseStyle));
  }
  return spans;
}

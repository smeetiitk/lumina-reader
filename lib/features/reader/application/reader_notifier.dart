import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/document_format.dart';
import '../../../core/persistence/library_store_provider.dart';
import '../../../core/persistence/local_library_store.dart';
import '../../documents/data/docx_text_extractor.dart';
import '../../documents/data/epub_book_loader.dart';
import '../../claude/application/claude_snippet_provider.dart';
import '../../viewer/application/pdf_find_provider.dart';
import 'reader_state.dart';

final readerProvider = NotifierProvider<ReaderNotifier, ReaderState>(
  ReaderNotifier.new,
);

class ReaderNotifier extends Notifier<ReaderState> {
  LocalLibraryStore get _store => ref.read(libraryStoreProvider);

  @override
  ReaderState build() => ReaderState.initial();

  Future<void> openPrimary(String path) async {
    state = state.copyWith(
      clearError: true,
      clearLoadedText: true,
      primaryPath: path,
    );
    try {
      final file = File(path);
      if (!await file.exists()) {
        throw FileSystemException('File not found', path);
      }
      final len = await file.length();
      if (len > 20 * 1024 * 1024) {
        throw StateError(
          'File exceeds 20MB in-memory limit. Split the document or use an external tool.',
        );
      }

      await _store.touchRecent(path);
      String? plain;
      String? epubTitle;
      final fmt = detectDocumentFormat(path);
      if (fmt == DocumentFormat.plainText) {
        plain = await file.readAsString();
      } else if (fmt == DocumentFormat.docx) {
        plain = await DocxTextExtractor.extract(path);
      } else if (fmt == DocumentFormat.epub) {
        final book = await EpubBookLoader.load(path);
        plain = book.fullText;
        epubTitle = book.title;
      } else {
        plain = null;
      }

      state = state.copyWith(
        primaryPath: path,
        loadedPlainText: plain,
        loadedEpubTitle: epubTitle,
        findQuery: '',
        textMatchStarts: [],
        textMatchIndex: 0,
        loadError: null,
      );
      ref.read(pdfFindQueryProvider.notifier).setQuery('');
      _recomputeMatches();
      _pullAnnotationsForFile(ReaderState.fileKeyForPath(path));
    } catch (e) {
      state = state.copyWith(
        loadError: e.toString(),
        clearLoadedText: true,
      );
    }
  }

  Future<void> openSecondary(String path) async {
    state = state.copyWith(secondaryPath: path, splitView: true);
    await _store.touchRecent(path);
  }

  void closeSecondary() {
    state = state.copyWith(clearSecondary: true, splitView: false);
  }

  void toggleSplit() {
    state = state.copyWith(splitView: !state.splitView);
    if (!state.splitView) {
      state = state.copyWith(clearSecondary: true);
    }
  }

  void setSidebar(SidebarSection s) => state = state.copyWith(sidebar: s);

  void toggleClaudePanel() {
    state = state.copyWith(claudePanelOpen: !state.claudePanelOpen);
  }

  void setTextScrollMode(TextScrollMode m) {
    state = state.copyWith(textScrollMode: m);
  }

  void setFindQuery(String q) {
    state = state.copyWith(findQuery: q);
    _recomputeMatches();
  }

  void nextMatch() {
    if (state.textMatchStarts.isEmpty) return;
    final next = (state.textMatchIndex + 1) % state.textMatchStarts.length;
    state = state.copyWith(textMatchIndex: next);
  }

  void prevMatch() {
    if (state.textMatchStarts.isEmpty) return;
    final prev = (state.textMatchIndex - 1 + state.textMatchStarts.length) %
        state.textMatchStarts.length;
    state = state.copyWith(textMatchIndex: prev);
  }

  void _recomputeMatches() {
    final text = state.loadedPlainText;
    final q = state.findQuery.trim();
    if (text == null || q.isEmpty) {
      state = state.copyWith(textMatchStarts: [], textMatchIndex: 0);
      return;
    }
    final lower = text.toLowerCase();
    final needle = q.toLowerCase();
    final starts = <int>[];
    var from = 0;
    while (from < lower.length) {
      final i = lower.indexOf(needle, from);
      if (i < 0) break;
      starts.add(i);
      from = i + needle.length;
    }
    state = state.copyWith(textMatchStarts: starts, textMatchIndex: 0);
  }

  void queueClaudeSnippet(String snippet) {
    ref.read(claudeSnippetProvider.notifier).setSnippet(snippet);
  }

  // --- Bookmarks & highlights ------------------------------------------------

  void addBookmarkForPrimary({required String label, int? pdfPage, double? scroll}) {
    final path = state.primaryPath;
    if (path == null) return;
    final id = state.newId();
    final b = BookmarkEntry(
      id: id,
      fileKey: ReaderState.fileKeyForPath(path),
      label: label,
      pdfPage: pdfPage,
      scrollOffset: scroll,
    );
    state = state.copyWith(bookmarks: [...state.bookmarks, b]);
    _persistAnnotationsForActiveFiles();
  }

  void addTextHighlight(int start, int end, int colorValue, {String? note}) {
    final path = state.primaryPath;
    if (path == null) return;
    final h = TextHighlightEntry(
      id: state.newId(),
      fileKey: ReaderState.fileKeyForPath(path),
      start: start,
      end: end,
      colorValue: colorValue,
      note: note,
    );
    state = state.copyWith(textHighlights: [...state.textHighlights, h]);
    _persistAnnotationsForActiveFiles();
  }

  void addPdfNote(int page, String note) {
    final path = state.primaryPath;
    if (path == null) return;
    final n = PdfAnchorNote(
      id: state.newId(),
      fileKey: ReaderState.fileKeyForPath(path),
      page: page,
      note: note,
    );
    state = state.copyWith(pdfNotes: [...state.pdfNotes, n]);
    _persistAnnotationsForActiveFiles();
  }

  void removeBookmark(String id) {
    state = state.copyWith(
      bookmarks: state.bookmarks.where((b) => b.id != id).toList(),
    );
    _persistAnnotationsForActiveFiles();
  }

  void removeHighlight(String id) {
    state = state.copyWith(
      textHighlights: state.textHighlights.where((h) => h.id != id).toList(),
    );
    _persistAnnotationsForActiveFiles();
  }

  void removePdfNote(String id) {
    state = state.copyWith(
      pdfNotes: state.pdfNotes.where((n) => n.id != id).toList(),
    );
    _persistAnnotationsForActiveFiles();
  }

  void _pullAnnotationsForFile(String fileKey) {
    final all = _store.annotationsByFile();
    final raw = all[fileKey];
    if (raw is! Map) {
      state = state.copyWith(
        bookmarks: [],
        textHighlights: [],
        pdfNotes: [],
      );
      return;
    }
    final map = Map<String, dynamic>.from(raw);
    state = state.copyWith(
      bookmarks: (map['bookmarks'] as List?)
              ?.map((e) => BookmarkEntry.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          [],
      textHighlights: (map['textHighlights'] as List?)
              ?.map((e) =>
                  TextHighlightEntry.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          [],
      pdfNotes: (map['pdfNotes'] as List?)
              ?.map((e) => PdfAnchorNote.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          [],
    );
  }

  void _persistAnnotationsForActiveFiles() {
    final path = state.primaryPath;
    if (path == null) return;
    final key = ReaderState.fileKeyForPath(path);
    final all = _store.annotationsByFile();
    all[key] = {
      'bookmarks': state.bookmarks.map((e) => e.toJson()).toList(),
      'textHighlights': state.textHighlights.map((e) => e.toJson()).toList(),
      'pdfNotes': state.pdfNotes.map((e) => e.toJson()).toList(),
    };
    _store.saveAnnotations(all);
  }

  Future<void> saveReadingPosition({int? pdfPage, double? scrollOffset}) async {
    final path = state.primaryPath;
    if (path == null) return;
    await _store.savePosition(path, pdfPage: pdfPage, scrollOffset: scrollOffset);
  }

  /// Local-only “sync” snapshot for simulated multi-device restore.
  Future<void> simulateSyncExport() async {
    await _store.writeSyncMirror({
      'positions': _store.positions(),
      'annotations': _store.annotationsByFile(),
      'exportedAt': DateTime.now().toIso8601String(),
    });
  }

  List<String> recentFiles() => _store.recentFiles();

  Map<String, dynamic>? syncSnapshot() => _store.readSyncMirror();
}

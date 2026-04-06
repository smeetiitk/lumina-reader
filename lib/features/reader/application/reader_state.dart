import 'package:uuid/uuid.dart';

import '../../../core/models/document_format.dart';

enum TextScrollMode {
  /// Single scrollable column (smooth).
  continuous,

  /// Chunked "screens" for keyboard page-down feel.
  paginated,
}

enum SidebarSection {
  library,
  bookmarks,
  notes,
}

class BookmarkEntry {
  BookmarkEntry({
    required this.id,
    required this.fileKey,
    required this.label,
    this.pdfPage,
    this.scrollOffset,
  });

  final String id;
  final String fileKey;
  final String label;
  final int? pdfPage;
  final double? scrollOffset;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileKey': fileKey,
        'label': label,
        if (pdfPage != null) 'pdfPage': pdfPage,
        if (scrollOffset != null) 'scroll': scrollOffset,
      };

  static BookmarkEntry fromJson(Map<String, dynamic> j) => BookmarkEntry(
        id: j['id'] as String,
        fileKey: j['fileKey'] as String,
        label: j['label'] as String,
        pdfPage: j['pdfPage'] as int?,
        scrollOffset: (j['scroll'] as num?)?.toDouble(),
      );
}

/// Text-range highlight for TXT/DOCX/EPUB (character indices into loaded string).
class TextHighlightEntry {
  TextHighlightEntry({
    required this.id,
    required this.fileKey,
    required this.start,
    required this.end,
    required this.colorValue,
    this.note,
  });

  final String id;
  final String fileKey;
  final int start;
  final int end;
  final int colorValue;
  final String? note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileKey': fileKey,
        'start': start,
        'end': end,
        'color': colorValue,
        if (note != null) 'note': note,
      };

  static TextHighlightEntry fromJson(Map<String, dynamic> j) => TextHighlightEntry(
        id: j['id'] as String,
        fileKey: j['fileKey'] as String,
        start: j['start'] as int,
        end: j['end'] as int,
        colorValue: j['color'] as int,
        note: j['note'] as String?,
      );
}

/// PDF-specific anchor when text coordinates are not captured (MVP).
class PdfAnchorNote {
  PdfAnchorNote({
    required this.id,
    required this.fileKey,
    required this.page,
    required this.note,
  });

  final String id;
  final String fileKey;
  final int page;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileKey': fileKey,
        'page': page,
        'note': note,
      };

  static PdfAnchorNote fromJson(Map<String, dynamic> j) => PdfAnchorNote(
        id: j['id'] as String,
        fileKey: j['fileKey'] as String,
        page: j['page'] as int,
        note: j['note'] as String,
      );
}

class ReaderState {
  ReaderState({
    this.primaryPath,
    this.secondaryPath,
    this.splitView = false,
    this.sidebar = SidebarSection.library,
    this.claudePanelOpen = true,
    this.textScrollMode = TextScrollMode.continuous,
    this.findQuery = '',
    this.textMatchStarts = const [],
    this.textMatchIndex = 0,
    this.loadedPlainText,
    this.loadedEpubTitle,
    this.loadError,
    this.bookmarks = const [],
    this.textHighlights = const [],
    this.pdfNotes = const [],
  });

  final String? primaryPath;
  final String? secondaryPath;
  final bool splitView;

  final SidebarSection sidebar;
  final bool claudePanelOpen;
  final TextScrollMode textScrollMode;

  /// Find-in-document for text engines (PDF uses pdfrx search internally).
  final String findQuery;
  final List<int> textMatchStarts;
  final int textMatchIndex;

  /// Cached plain text for primary document when format is text-like.
  final String? loadedPlainText;
  final String? loadedEpubTitle;

  final String? loadError;

  final List<BookmarkEntry> bookmarks;
  final List<TextHighlightEntry> textHighlights;
  final List<PdfAnchorNote> pdfNotes;

  static ReaderState initial() => ReaderState();

  DocumentFormat? get primaryFormat =>
      primaryPath == null ? null : detectDocumentFormat(primaryPath!);

  DocumentFormat? get secondaryFormat =>
      secondaryPath == null ? null : detectDocumentFormat(secondaryPath!);

  ReaderState copyWith({
    String? primaryPath,
    String? secondaryPath,
    bool? splitView,
    SidebarSection? sidebar,
    bool? claudePanelOpen,
    TextScrollMode? textScrollMode,
    String? findQuery,
    List<int>? textMatchStarts,
    int? textMatchIndex,
    String? loadedPlainText,
    String? loadedEpubTitle,
    String? loadError,
    List<BookmarkEntry>? bookmarks,
    List<TextHighlightEntry>? textHighlights,
    List<PdfAnchorNote>? pdfNotes,
    bool clearPrimary = false,
    bool clearSecondary = false,
    bool clearLoadedText = false,
    bool clearError = false,
  }) {
    return ReaderState(
      primaryPath: clearPrimary ? null : (primaryPath ?? this.primaryPath),
      secondaryPath: clearSecondary ? null : (secondaryPath ?? this.secondaryPath),
      splitView: splitView ?? this.splitView,
      sidebar: sidebar ?? this.sidebar,
      claudePanelOpen: claudePanelOpen ?? this.claudePanelOpen,
      textScrollMode: textScrollMode ?? this.textScrollMode,
      findQuery: findQuery ?? this.findQuery,
      textMatchStarts: textMatchStarts ?? this.textMatchStarts,
      textMatchIndex: textMatchIndex ?? this.textMatchIndex,
      loadedPlainText:
          clearLoadedText ? null : (loadedPlainText ?? this.loadedPlainText),
      loadedEpubTitle:
          clearLoadedText ? null : (loadedEpubTitle ?? this.loadedEpubTitle),
      loadError: clearError ? null : (loadError ?? this.loadError),
      bookmarks: bookmarks ?? this.bookmarks,
      textHighlights: textHighlights ?? this.textHighlights,
      pdfNotes: pdfNotes ?? this.pdfNotes,
    );
  }

  static String fileKeyForPath(String path) => path.toLowerCase().trim();

  String newId() => const Uuid().v4();
}

# Universal Reader (Flutter / Windows)

Offline-first document reader with smart reading themes, find-in-document, annotations, local library persistence, and a **Claude** side panel backed by a mock API (swap in Anthropic HTTP calls later).

## Requirements

- Flutter 3.24+ (tested with Flutter 3.41 / Dart 3.11)
- Windows 10/11
- Visual Studio 2022 with **Desktop development with C++** (for `flutter build windows`)

## Run (debug)

```bash
cd universal_doc_reader
flutter pub get
flutter run -d windows
```

## Run (release)

```bash
flutter build windows --release
```

Executable: `build\windows\x64\runner\Release\universal_doc_reader.exe`

## Tests

```bash
flutter test
```

## Project layout (feature-based)

| Area | Path | Role |
|------|------|------|
| App shell | `lib/features/shell/` | Navigation rail, sidebar, find bar, drag-and-drop, Claude panel host |
| Reader state | `lib/features/reader/application/` | Riverpod `ReaderNotifier`, bookmarks, highlights, positions |
| Viewers | `lib/features/viewer/presentation/` | PDF (`pdfrx`), text (`SelectableText.rich`), images |
| Documents | `lib/features/documents/data/` | DOCX ZIP/XML extract, EPUB (`epubx`) flatten to plain text |
| Claude / summary | `lib/features/claude/`, `lib/features/summary/` | `ClaudeApiPlaceholder`, `SummaryService` |
| Theme | `lib/core/theme/` | `ReadingPalette` (AMOLED / soft gray / sepia), eye-comfort overlay |
| Persistence | `lib/core/persistence/` | `SharedPreferences` JSON for recents, positions, annotations, sync mirror |

## Packages (recommended stack)

| Use case | Package in this project | Notes |
|----------|-------------------------|--------|
| PDF view + text search (desktop) | [`pdfrx`](https://pub.dev/packages/pdfrx) | PDFium-based; includes `PdfTextSearcher`, lazy rendering, Windows support |
| PDF (alternative) | [`pdfx`](https://pub.dev/packages/pdfx) | Good for viewing; `PdfViewPinch` not supported on Windows — use `PdfView` |
| DOCX text | `archive` + `xml` | Full fidelity needs OOXML tables/images; this MVP extracts `w:t` runs |
| EPUB | [`epubx`](https://pub.dev/packages/epubx) | Parses to chapters; HTML stripped to plain text for reading |
| State | [`flutter_riverpod`](https://pub.dev/packages/flutter_riverpod) | `Notifier` / `NotifierProvider` pattern |
| Desktop drop | [`desktop_drop`](https://pub.dev/packages/desktop_drop) | File drop on Windows |
| File picker | [`file_picker`](https://pub.dev/packages/file_picker) | `FilePicker.pickFiles()` |

## “Open with” on Windows

Flutter does not register file associations automatically. To associate extensions with your built `.exe`, add registry keys under `HKEY_CURRENT_USER\Software\Classes` (per user) or use an installer (e.g. Inno Setup, MSIX) that declares `ProgId` and `Application` entries for `.pdf`, `.epub`, etc.

## Claude API (production)

Replace `lib/features/claude/data/claude_api_placeholder.dart` with HTTP calls to [Anthropic Messages API](https://docs.anthropic.com/claude/reference/messages_post). Keep the same method signatures so `ClaudePanel` and `SummaryService` stay unchanged. Store API keys outside source (Windows Credential Manager or encrypted local store).

## Sync simulation

**Simulate sync export** writes a JSON snapshot (positions + annotations) via `LocalLibraryStore.writeSyncMirror`. A second device would read the same structure — here it is local-only for demonstration.

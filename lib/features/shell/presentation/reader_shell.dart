import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/document_format.dart';
import '../../../core/theme/reading_palette.dart';
import '../../../core/theme/reading_theme.dart';
import '../../claude/presentation/claude_panel.dart';
import '../../di/providers.dart';
import '../../reader/application/reader_notifier.dart';
import '../../reader/application/reader_state.dart';
import '../../viewer/application/pdf_find_provider.dart';
import '../../viewer/presentation/document_area.dart';
import '../../viewer/presentation/text_document_view.dart';

/// Primary window: library rail, optional index sidebar, reader, find bar, Claude tab.
class ReaderShell extends ConsumerStatefulWidget {
  const ReaderShell({super.key});

  @override
  ConsumerState<ReaderShell> createState() => _ReaderShellState();
}

class _ReaderShellState extends ConsumerState<ReaderShell> {
  final _findCtrl = TextEditingController();

  @override
  void dispose() {
    _findCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(readingThemeProvider);
    final palette = ref.watch(readingPaletteProvider);
    final reader = ref.watch(readerProvider);
    final notifier = ref.read(readerProvider.notifier);

    ref.listen(readerProvider.select((s) => s.findQuery), (prev, next) {
      if (_findCtrl.text != next) {
        _findCtrl.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      }
    });

    final showChrome = !theme.focusMode;
    final path = reader.primaryPath;
    final fmt = path != null ? detectDocumentFormat(path) : null;
    final isPdf = fmt == DocumentFormat.pdf;

    return Focus(
      autofocus: true,
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.keyO, control: true): () => _pickFile(notifier),
          const SingleActivator(LogicalKeyboardKey.keyF, control: true): () {
            // Focus find: rely on user clicking find bar on desktop
          },
          const SingleActivator(LogicalKeyboardKey.f11): () {
            ref.read(readingThemeProvider.notifier).toggleFocusMode();
          },
        },
        child: Stack(
          children: [
            Scaffold(
              backgroundColor: palette.canvas,
              appBar: showChrome
                  ? AppBar(
                      title: Text(
                        reader.primaryPath == null
                            ? 'Universal Reader'
                            : reader.primaryPath!.split(RegExp(r'[\\/]')).last,
                        style: TextStyle(color: palette.textPrimary, fontSize: 15),
                      ),
                      backgroundColor: palette.surfaceElevated,
                      elevation: 0,
                      surfaceTintColor: Colors.transparent,
                      actions: [
                        IconButton(
                          tooltip: 'Open file (Ctrl+O)',
                          onPressed: () => _pickFile(notifier),
                          icon: Icon(Icons.folder_open, color: palette.textSecondary),
                        ),
                        IconButton(
                          tooltip: 'Bookmark',
                          onPressed: reader.primaryPath == null
                              ? null
                              : () => _bookmarkDialog(context, notifier, reader),
                          icon: Icon(Icons.bookmark_add_outlined, color: palette.textSecondary),
                        ),
                        IconButton(
                          tooltip: 'PDF note (current format)',
                          onPressed: reader.primaryPath != null && isPdf
                              ? () => _pdfNoteDialog(context, notifier)
                              : null,
                          icon: Icon(Icons.sticky_note_2_outlined, color: palette.textSecondary),
                        ),
                        IconButton(
                          tooltip: 'Summarize',
                          onPressed: () => _summarize(context),
                          icon: Icon(Icons.summarize_outlined, color: palette.textSecondary),
                        ),
                        IconButton(
                          tooltip: 'Highlight from clipboard',
                          onPressed: () => _highlightClipboard(context, notifier, reader),
                          icon: Icon(Icons.format_color_fill, color: palette.textSecondary),
                        ),
                        IconButton(
                          tooltip: 'Toggle Claude panel',
                          onPressed: notifier.toggleClaudePanel,
                          icon: Icon(
                            reader.claudePanelOpen ? Icons.auto_awesome : Icons.auto_awesome_outlined,
                            color: palette.accent,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Split view (second file)',
                          onPressed: reader.primaryPath == null
                              ? null
                              : () async {
                                  if (!reader.splitView) {
                                    final r = await FilePicker.pickFiles();
                                    if (r != null && r.files.single.path != null) {
                                      await notifier.openSecondary(r.files.single.path!);
                                    }
                                  } else {
                                    notifier.closeSecondary();
                                  }
                                },
                          icon: Icon(Icons.vertical_split, color: palette.textSecondary),
                        ),
                        IconButton(
                          tooltip: 'Focus mode (F11)',
                          onPressed: () => ref.read(readingThemeProvider.notifier).toggleFocusMode(),
                          icon: Icon(Icons.fit_screen, color: palette.textSecondary),
                        ),
                        IconButton(
                          tooltip: 'Simulate sync export',
                          onPressed: () async {
                            await notifier.simulateSyncExport();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Local sync snapshot saved.')),
                              );
                            }
                          },
                          icon: Icon(Icons.sync, color: palette.textSecondary),
                        ),
                        PopupMenuButton<String>(
                          icon: Icon(Icons.palette_outlined, color: palette.textSecondary),
                          color: palette.surfaceElevated,
                          onSelected: (v) {
                            if (v == 'amoled') {
                              ref.read(readingThemeProvider.notifier).setVariant(ReadingThemeVariant.pureBlack);
                            } else if (v == 'soft') {
                              ref.read(readingThemeProvider.notifier).setVariant(ReadingThemeVariant.softDarkGray);
                            } else if (v == 'sepia') {
                              ref.read(readingThemeProvider.notifier).setVariant(ReadingThemeVariant.sepiaDark);
                            } else if (v == 'continuous') {
                              notifier.setTextScrollMode(TextScrollMode.continuous);
                            } else if (v == 'paginated') {
                              notifier.setTextScrollMode(TextScrollMode.paginated);
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'amoled',
                              child: Text('Theme: Pure black', style: TextStyle(color: palette.textPrimary)),
                            ),
                            PopupMenuItem(
                              value: 'soft',
                              child: Text('Theme: Soft gray', style: TextStyle(color: palette.textPrimary)),
                            ),
                            PopupMenuItem(
                              value: 'sepia',
                              child: Text('Theme: Sepia dark', style: TextStyle(color: palette.textPrimary)),
                            ),
                            const PopupMenuDivider(),
                            PopupMenuItem(
                              value: 'continuous',
                              child: Text('Text: Continuous scroll', style: TextStyle(color: palette.textPrimary)),
                            ),
                            PopupMenuItem(
                              value: 'paginated',
                              child: Text('Text: Paginated', style: TextStyle(color: palette.textPrimary)),
                            ),
                          ],
                        ),
                      ],
                    )
                  : null,
              body: Column(
                children: [
                  if (showChrome)
                    _FindStrip(
                      palette: palette,
                      findCtrl: _findCtrl,
                      reader: reader,
                      notifier: notifier,
                      isPdf: isPdf,
                      ref: ref,
                    ),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showChrome) _SideRail(palette: palette, reader: reader, notifier: notifier),
                        if (showChrome)
                          VerticalDivider(width: 1, thickness: 1, color: palette.border),
                        if (showChrome)
                          SizedBox(
                            width: 260,
                            child: ColoredBox(
                              color: palette.surface,
                              child: const SidebarBody(),
                            ),
                          ),
                        if (showChrome) VerticalDivider(width: 1, thickness: 1, color: palette.border),
                        Expanded(
                          child: DropTarget(
                            onDragDone: (d) async {
                              if (d.files.isEmpty) return;
                              final path = d.files.first.path;
                              if (path.isEmpty) return;
                              await notifier.openPrimary(path);
                            },
                            child: ColoredBox(
                              color: palette.canvas,
                              child: reader.splitView &&
                                      reader.secondaryPath != null &&
                                      reader.primaryPath != null
                                  ? Row(
                                      children: [
                                        Expanded(
                                          child: DocumentArea(path: reader.primaryPath!, palette: palette),
                                        ),
                                        VerticalDivider(width: 1, color: palette.border),
                                        Expanded(
                                          child: DocumentArea(path: reader.secondaryPath!, palette: palette),
                                        ),
                                      ],
                                    )
                                  : path == null
                                      ? _EmptyState(palette: palette, onOpen: () => _pickFile(notifier))
                                      : DocumentArea(path: path, palette: palette),
                            ),
                          ),
                        ),
                        if (reader.claudePanelOpen && showChrome)
                          ClaudePanel(palette: palette, width: 340),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (theme.focusMode)
              Positioned(
                left: 12,
                top: 12,
                child: Material(
                  color: palette.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                  child: IconButton(
                    tooltip: 'Exit focus mode (F11)',
                    onPressed: () => ref.read(readingThemeProvider.notifier).toggleFocusMode(),
                    icon: Icon(Icons.close_fullscreen, color: palette.textPrimary),
                  ),
                ),
              ),
            if (theme.eyeComfortIntensity > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color: ReadingPalette.eyeComfortTint(theme.eyeComfortIntensity),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _bookmarkDialog(
    BuildContext context,
    ReaderNotifier notifier,
    ReaderState reader,
  ) async {
    final labelCtrl = TextEditingController(text: 'Bookmark');
    final pageCtrl = TextEditingController();
    final isPdf = reader.primaryPath != null && detectDocumentFormat(reader.primaryPath!) == DocumentFormat.pdf;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add bookmark'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: labelCtrl,
              decoration: const InputDecoration(labelText: 'Label'),
            ),
            if (isPdf) ...[
              const SizedBox(height: 12),
              TextField(
                controller: pageCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'PDF page number'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              var page = int.tryParse(pageCtrl.text.trim());
              if (isPdf && page == null) page = 1;
              notifier.addBookmarkForPrimary(
                label: labelCtrl.text.trim().isEmpty ? 'Bookmark' : labelCtrl.text.trim(),
                pdfPage: isPdf ? page : null,
              );
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _pdfNoteDialog(BuildContext context, ReaderNotifier notifier) async {
    final pageCtrl = TextEditingController(text: '1');
    final noteCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('PDF note'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: pageCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Page'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Note'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final p = int.tryParse(pageCtrl.text.trim()) ?? 1;
              final n = noteCtrl.text.trim();
              if (n.isNotEmpty) notifier.addPdfNote(p, n);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickFile(ReaderNotifier notifier) async {
    final r = await FilePicker.pickFiles();
    if (r != null && r.files.single.path != null) {
      await notifier.openPrimary(r.files.single.path!);
    }
  }

  Future<void> _summarize(BuildContext context) async {
    final reader = ref.read(readerProvider);
    final text = reader.loadedPlainText;
    if (text == null || text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Open TXT, DOCX, or EPUB to summarize extracted text.')),
      );
      return;
    }
    final svc = ref.read(summaryServiceProvider);
    final res = await svc.summarizeDocument(text: text, title: reader.loadedEpubTitle);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Summary'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(res.shortParagraph),
              const SizedBox(height: 12),
              ...res.bullets.map(
                (b) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• '),
                      Expanded(child: Text(b)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _highlightClipboard(
    BuildContext context,
    ReaderNotifier notifier,
    ReaderState reader,
  ) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!context.mounted) return;
    final clip = data?.text?.trim();
    if (clip == null || clip.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Clipboard is empty.')),
      );
      return;
    }
    final text = reader.loadedPlainText;
    if (text == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No text document active.')),
      );
      return;
    }
    final i = text.indexOf(clip);
    if (i < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Clipboard text not found in document.')),
      );
      return;
    }
    notifier.addTextHighlight(i, i + clip.length, kDefaultHighlightArgb);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Highlight added.')),
    );
  }
}

class _FindStrip extends StatelessWidget {
  const _FindStrip({
    required this.palette,
    required this.findCtrl,
    required this.reader,
    required this.notifier,
    required this.isPdf,
    required this.ref,
  });

  final ReadingPalette palette;
  final TextEditingController findCtrl;
  final ReaderState reader;
  final ReaderNotifier notifier;
  final bool isPdf;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            Icon(Icons.search, size: 18, color: palette.textSecondary),
            const SizedBox(width: 8),
            SizedBox(
              width: 280,
              child: TextField(
                controller: findCtrl,
                style: TextStyle(color: palette.textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: isPdf ? 'Find in PDF…' : 'Find in document…',
                  hintStyle: TextStyle(color: palette.textSecondary),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: palette.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: palette.accent),
                  ),
                ),
                onChanged: (v) {
                  if (isPdf) {
                    ref.read(pdfFindQueryProvider.notifier).setQuery(v);
                  } else {
                    notifier.setFindQuery(v);
                  }
                },
              ),
            ),
            if (!isPdf && reader.findQuery.trim().isNotEmpty && reader.textMatchStarts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(
                  '${reader.textMatchIndex + 1} / ${reader.textMatchStarts.length}',
                  style: TextStyle(color: palette.textSecondary, fontSize: 12),
                ),
              ),
            IconButton(
              tooltip: 'Previous match',
              onPressed: !isPdf && reader.textMatchStarts.isNotEmpty ? notifier.prevMatch : null,
              icon: Icon(Icons.keyboard_arrow_up, color: palette.textSecondary),
            ),
            IconButton(
              tooltip: 'Next match',
              onPressed: !isPdf && reader.textMatchStarts.isNotEmpty ? notifier.nextMatch : null,
              icon: Icon(Icons.keyboard_arrow_down, color: palette.textSecondary),
            ),
            const Spacer(),
            Text(
              'Font',
              style: TextStyle(color: palette.textSecondary, fontSize: 11),
            ),
            SizedBox(
              width: 120,
              child: Slider(
                value: ref.watch(readingThemeProvider).fontSize,
                min: 12,
                max: 28,
                divisions: 16,
                label: '${ref.watch(readingThemeProvider).fontSize.round()} pt',
                onChanged: (v) => ref.read(readingThemeProvider.notifier).setFontSize(v),
              ),
            ),
            Text('Eye', style: TextStyle(color: palette.textSecondary, fontSize: 11)),
            SizedBox(
              width: 100,
              child: Slider(
                value: ref.watch(readingThemeProvider).eyeComfortIntensity,
                onChanged: (v) => ref.read(readingThemeProvider.notifier).setEyeComfort(v),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.palette,
    required this.reader,
    required this.notifier,
  });

  final ReadingPalette palette;
  final ReaderState reader;
  final ReaderNotifier notifier;

  @override
  Widget build(BuildContext context) {
    return NavigationRail(
      backgroundColor: palette.surface,
      selectedIndex: reader.sidebar.index,
      onDestinationSelected: (i) => notifier.setSidebar(SidebarSection.values[i]),
      labelType: NavigationRailLabelType.all,
      indicatorColor: palette.accent.withValues(alpha: 0.2),
      selectedLabelTextStyle: TextStyle(color: palette.textPrimary, fontSize: 11),
      unselectedLabelTextStyle: TextStyle(color: palette.textSecondary, fontSize: 11),
      destinations: const [
        NavigationRailDestination(
          icon: Icon(Icons.library_books_outlined),
          selectedIcon: Icon(Icons.library_books),
          label: Text('Library'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.bookmark_outline),
          selectedIcon: Icon(Icons.bookmark),
          label: Text('Marks'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.note_outlined),
          selectedIcon: Icon(Icons.note),
          label: Text('Notes'),
        ),
      ],
      minWidth: 72,
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.palette, required this.onOpen});

  final ReadingPalette palette;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, size: 56, color: palette.textSecondary),
            const SizedBox(height: 16),
            Text(
              'Open a document or drop a file here',
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.textPrimary, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'PDF · DOCX · TXT · EPUB · Images',
              style: TextStyle(color: palette.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.folder_open),
              label: const Text('Choose file'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sidebar: recent files, bookmarks, or notes for the active document.
class SidebarBody extends ConsumerWidget {
  const SidebarBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = ref.watch(readingPaletteProvider);
    final reader = ref.watch(readerProvider);
    final notifier = ref.read(readerProvider.notifier);

    switch (reader.sidebar) {
      case SidebarSection.library:
        final recent = notifier.recentFiles();
        if (recent.isEmpty) {
          return Center(
            child: Text('No recent files', style: TextStyle(color: palette.textSecondary, fontSize: 13)),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: recent.length,
          itemBuilder: (context, i) {
            final p = recent[i];
            return ListTile(
              dense: true,
              title: Text(
                p.split(RegExp(r'[\\/]')).last,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: palette.textPrimary, fontSize: 13),
              ),
              subtitle: Text(
                p,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: palette.textSecondary, fontSize: 10),
              ),
              onTap: () => notifier.openPrimary(p),
            );
          },
        );
      case SidebarSection.bookmarks:
        final marks = reader.bookmarks;
        if (marks.isEmpty) {
          return Center(
            child: Text('No bookmarks', style: TextStyle(color: palette.textSecondary, fontSize: 13)),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: marks.length,
          itemBuilder: (context, i) {
            final b = marks[i];
            return ListTile(
              dense: true,
              title: Text(b.label, style: TextStyle(color: palette.textPrimary, fontSize: 13)),
              subtitle: Text(
                b.pdfPage != null ? 'Page ${b.pdfPage}' : 'Scroll ${b.scrollOffset?.toStringAsFixed(0) ?? "-"}',
                style: TextStyle(color: palette.textSecondary, fontSize: 11),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: () => notifier.removeBookmark(b.id),
              ),
            );
          },
        );
      case SidebarSection.notes:
        final hl = reader.textHighlights;
        final pdf = reader.pdfNotes;
        if (hl.isEmpty && pdf.isEmpty) {
          return Center(
            child: Text(
              'No highlights or PDF notes',
              style: TextStyle(color: palette.textSecondary, fontSize: 13),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(8),
          children: [
            ...hl.map(
              (h) => Card(
                color: palette.surfaceElevated,
                child: ListTile(
                  title: Text(
                    'Text ${h.start}–${h.end}',
                    style: TextStyle(color: palette.textPrimary, fontSize: 12),
                  ),
                  subtitle: Text(
                    h.note ?? '—',
                    style: TextStyle(color: palette.textSecondary, fontSize: 11),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18),
                    onPressed: () => notifier.removeHighlight(h.id),
                  ),
                ),
              ),
            ),
            ...pdf.map(
              (n) => Card(
                color: palette.surfaceElevated,
                child: ListTile(
                  title: Text(
                    'PDF p.${n.page}',
                    style: TextStyle(color: palette.textPrimary, fontSize: 12),
                  ),
                  subtitle: Text(
                    n.note,
                    style: TextStyle(color: palette.textSecondary, fontSize: 11),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18),
                    onPressed: () => notifier.removePdfNote(n.id),
                  ),
                ),
              ),
            ),
          ],
        );
    }
  }
}

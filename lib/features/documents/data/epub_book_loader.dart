import 'dart:io';

import 'package:epubx/epubx.dart';
import 'package:html/parser.dart' as html_parser;

/// Loads EPUB into a linear body string + chapter titles for navigation.
class EpubBookLoader {
  static Future<EpubLoadedBook> load(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    EpubBook book;
    try {
      book = await EpubReader.readBook(bytes);
    } catch (e) {
      throw FormatException('Could not parse EPUB (file may be corrupt): $e');
    }
    final chapters = <EpubChapterSection>[];
    void walk(EpubChapter? ch, int depth) {
      if (ch == null) return;
      final raw = ch.HtmlContent ?? '';
      final plain = _htmlToPlain(raw);
      if (plain.trim().isNotEmpty) {
        chapters.add(
          EpubChapterSection(
            title: ch.Title ?? 'Section',
            plainText: plain,
            depth: depth,
          ),
        );
      }
      for (final sub in ch.SubChapters ?? const <EpubChapter>[]) {
        walk(sub, depth + 1);
      }
    }

    for (final root in book.Chapters ?? const <EpubChapter>[]) {
      walk(root, 0);
    }

    if (chapters.isEmpty) {
      throw const FormatException('EPUB contains no readable chapters');
    }

    final full = StringBuffer();
    for (var i = 0; i < chapters.length; i++) {
      final c = chapters[i];
      full.writeln('\n\n## ${c.title}\n');
      full.writeln(c.plainText);
    }

    return EpubLoadedBook(
      title: book.Title ?? 'Untitled',
      author: book.Author,
      fullText: full.toString(),
      chapters: chapters,
    );
  }

  static String _htmlToPlain(String html) {
    if (html.isEmpty) return '';
    final doc = html_parser.parse(html);
    return doc.body?.text ?? doc.documentElement?.text ?? '';
  }
}

class EpubLoadedBook {
  EpubLoadedBook({
    required this.title,
    required this.author,
    required this.fullText,
    required this.chapters,
  });

  final String title;
  final String? author;
  final String fullText;
  final List<EpubChapterSection> chapters;
}

class EpubChapterSection {
  EpubChapterSection({
    required this.title,
    required this.plainText,
    required this.depth,
  });

  final String title;
  final String plainText;
  final int depth;
}

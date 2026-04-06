import 'dart:io';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// DOCX is a ZIP of XML; we pull `word/document.xml` and concatenate `w:t` runs.
class DocxTextExtractor {
  static Future<String> extract(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    final arch = ZipDecoder().decodeBytes(bytes);
    final doc = arch.files.cast<ArchiveFile?>().firstWhere(
          (f) => f?.name == 'word/document.xml',
          orElse: () => null,
        );
    if (doc == null) {
      throw const FormatException('word/document.xml not found — invalid DOCX');
    }
    final content = doc.content;
    final xmlStr = String.fromCharCodes(content as List<int>);
    final xml = XmlDocument.parse(xmlStr);
    final root = xml.rootElement;
    final buf = StringBuffer();
    for (final node in root.descendants) {
      if (node is! XmlElement) continue;
      final el = node;
      if (el.name.local == 't') {
        buf.write(el.innerText);
      } else if (el.name.local == 'tab') {
        buf.write('\t');
      } else if (el.name.local == 'br') {
        buf.writeln();
      }
    }
    final text = buf.toString();
    if (text.trim().isEmpty) {
      throw const FormatException('No extractable text in DOCX');
    }
    return text;
  }
}

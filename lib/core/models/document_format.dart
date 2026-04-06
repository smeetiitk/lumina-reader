import 'package:path/path.dart' as p;

/// Supported document kinds for routing to the correct rendering engine.
enum DocumentFormat {
  pdf,
  docx,
  plainText,
  epub,
  image,
  unknown,
}

DocumentFormat detectDocumentFormat(String filePath) {
  final ext = p.extension(filePath).toLowerCase();
  switch (ext) {
    case '.pdf':
      return DocumentFormat.pdf;
    case '.docx':
      return DocumentFormat.docx;
    case '.txt':
    case '.md':
    case '.log':
    case '.json':
    case '.xml':
    case '.csv':
      return DocumentFormat.plainText;
    case '.epub':
      return DocumentFormat.epub;
    case '.png':
    case '.jpg':
    case '.jpeg':
    case '.gif':
    case '.webp':
    case '.bmp':
      return DocumentFormat.image;
    default:
      return DocumentFormat.unknown;
  }
}

String formatLabel(DocumentFormat f) {
  switch (f) {
    case DocumentFormat.pdf:
      return 'PDF';
    case DocumentFormat.docx:
      return 'Word';
    case DocumentFormat.plainText:
      return 'Text';
    case DocumentFormat.epub:
      return 'EPUB';
    case DocumentFormat.image:
      return 'Image';
    case DocumentFormat.unknown:
      return 'Unknown';
  }
}

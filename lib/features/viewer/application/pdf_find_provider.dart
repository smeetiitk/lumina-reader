import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Drives [PdfTextSearcher] when the find bar changes for PDF documents.
class PdfFindQuery extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String q) => state = q;
}

final pdfFindQueryProvider = NotifierProvider<PdfFindQuery, String>(PdfFindQuery.new);

import '../../claude/data/claude_api_placeholder.dart';

/// Thin facade so UI can swap between mock and real summarization.
class SummaryService {
  SummaryService(this._claude);

  final ClaudeApiPlaceholder _claude;

  Future<ClaudeSummaryResult> summarizeDocument({
    required String text,
    String? title,
  }) =>
      _claude.summarize(fullText: text, title: title);
}

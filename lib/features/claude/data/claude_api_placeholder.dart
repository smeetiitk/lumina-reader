/// Replace [ClaudeApiPlaceholder] with HTTP calls to Anthropic's Messages API.
/// Keep the same method signatures so UI layers stay unchanged.
///
/// Suggested production stack:
/// - `package:http` or `dio` for requests
/// - Store API key in Windows Credential Manager or `flutter_secure_storage`
/// - Stream SSE responses into the chat panel
class ClaudeApiPlaceholder {
  ClaudeApiPlaceholder();

  /// Simulated latency to mimic network round-trip.
  Future<void> _delay() => Future<void>.delayed(const Duration(milliseconds: 400));

  /// Send user message with optional document/selection context.
  Future<String> sendMessage({
    required String userMessage,
    String? documentExcerpt,
    String? documentTitle,
  }) async {
    await _delay();
    final buf = StringBuffer()
      ..writeln('(Mock Claude) ')
      ..writeln()
      ..writeln('You asked: $userMessage');
    if (documentTitle != null) {
      buf.writeln('\nDocument: $documentTitle');
    }
    if (documentExcerpt != null && documentExcerpt.trim().isNotEmpty) {
      final clip = documentExcerpt.length > 800
          ? '${documentExcerpt.substring(0, 800)}…'
          : documentExcerpt;
      buf.writeln('\n--- Selection context ---\n$clip');
    }
    buf.writeln(
      '\n---\nWire [ClaudeApiPlaceholder.sendMessage] to POST /v1/messages.',
    );
    return buf.toString();
  }

  /// Full-document or selection summarization (bullet + short paragraph).
  Future<ClaudeSummaryResult> summarize({
    required String fullText,
    String? title,
  }) async {
    await _delay();
    final words = fullText.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    return ClaudeSummaryResult(
      shortParagraph:
          '(Mock) This document${title != null ? ' (“$title”)' : ''} has roughly $words words. '
          'Replace this with an API-backed summary using Claude.',
      bullets: const [
        'Key idea #1: connect Anthropic API here',
        'Key idea #2: stream tokens for responsive UX',
        'Key idea #3: redact secrets before sending',
      ],
    );
  }
}

class ClaudeSummaryResult {
  ClaudeSummaryResult({
    required this.shortParagraph,
    required this.bullets,
  });

  final String shortParagraph;
  final List<String> bullets;
}

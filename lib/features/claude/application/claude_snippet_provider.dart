import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Injects text into the Claude panel input field.
class ClaudeSnippet extends Notifier<String?> {
  @override
  String? build() => null;

  void setSnippet(String? value) => state = value;
}

final claudeSnippetProvider = NotifierProvider<ClaudeSnippet, String?>(ClaudeSnippet.new);

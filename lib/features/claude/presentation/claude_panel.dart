import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/reading_palette.dart';
import '../../claude/application/claude_snippet_provider.dart';
import '../../di/providers.dart';
import '../../reader/application/reader_notifier.dart';

/// Side panel chat wired to [ClaudeApiPlaceholder]; swap the implementation
/// for production Anthropic calls without touching UI structure.
class ClaudePanel extends ConsumerStatefulWidget {
  const ClaudePanel({
    super.key,
    required this.palette,
    required this.width,
  });

  final ReadingPalette palette;
  final double width;

  @override
  ConsumerState<ClaudePanel> createState() => _ClaudePanelState();
}

class _ClaudePanelState extends ConsumerState<ClaudePanel> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_ClaudeMsg>[];

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reader = ref.watch(readerProvider);
    ref.listen<String?>(claudeSnippetProvider, (_, snippet) {
      if (snippet != null && snippet.isNotEmpty) {
        _text.text = snippet;
        ref.read(claudeSnippetProvider.notifier).setSnippet(null);
      }
    });

    return Material(
      color: widget.palette.surfaceElevated,
      child: SizedBox(
        width: widget.width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome, color: widget.palette.accent, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Claude',
                    style: TextStyle(
                      color: widget.palette.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Clear chat',
                    onPressed: () => setState(() => _messages.clear()),
                    icon: Icon(Icons.delete_outline, color: widget.palette.textSecondary, size: 20),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: widget.palette.border),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(12),
                itemCount: _messages.length,
                itemBuilder: (context, i) {
                  final m = _messages[i];
                  return Align(
                    alignment: m.user ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      constraints: BoxConstraints(maxWidth: widget.width * 0.92),
                      decoration: BoxDecoration(
                        color: m.user
                            ? widget.palette.accent.withValues(alpha: 0.18)
                            : widget.palette.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: widget.palette.border),
                      ),
                      child: SelectableText(
                        m.text,
                        style: TextStyle(
                          color: widget.palette.textPrimary,
                          height: 1.35,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (reader.primaryPath != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Doc: ${reader.primaryPath}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: widget.palette.textSecondary, fontSize: 11),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      maxLines: 4,
                      minLines: 1,
                      style: TextStyle(color: widget.palette.textPrimary, fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: 'Ask about the document…',
                        hintStyle: TextStyle(color: widget.palette.textSecondary),
                        filled: true,
                        fillColor: widget.palette.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: widget.palette.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: widget.palette.accent),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _send,
                    child: const Icon(Icons.send, size: 18),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _send() async {
    final q = _text.text.trim();
    if (q.isEmpty) return;
    final reader = ref.read(readerProvider);
    setState(() {
      _messages.add(_ClaudeMsg(true, q));
    });
    _text.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });

    final api = ref.read(claudeApiProvider);
    final reply = await api.sendMessage(
      userMessage: q,
      documentExcerpt: reader.loadedPlainText,
      documentTitle: reader.loadedEpubTitle ?? reader.primaryPath,
    );
    if (!mounted) return;
    setState(() => _messages.add(_ClaudeMsg(false, reply)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }
}

class _ClaudeMsg {
  _ClaudeMsg(this.user, this.text);

  final bool user;
  final String text;
}

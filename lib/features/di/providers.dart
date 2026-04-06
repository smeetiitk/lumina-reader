import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../claude/data/claude_api_placeholder.dart';
import '../summary/data/summary_service.dart';

final claudeApiProvider = Provider<ClaudeApiPlaceholder>(
  (ref) => ClaudeApiPlaceholder(),
);

final summaryServiceProvider = Provider<SummaryService>(
  (ref) => SummaryService(ref.watch(claudeApiProvider)),
);

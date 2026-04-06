import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local_library_store.dart';

/// Injected in [main] via [ProviderScope] override after async initialization.
final libraryStoreProvider = Provider<LocalLibraryStore>((ref) {
  throw StateError('libraryStoreProvider: initialize in main() with override');
});

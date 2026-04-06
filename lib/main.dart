import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/persistence/library_store_provider.dart';
import 'core/persistence/local_library_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await LocalLibraryStore.open();

  runApp(
    ProviderScope(
      overrides: [
        libraryStoreProvider.overrideWithValue(store),
      ],
      child: const DocReaderApp(),
    ),
  );
}

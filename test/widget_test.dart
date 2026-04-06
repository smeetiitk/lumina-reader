import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_doc_reader/app.dart';
import 'package:universal_doc_reader/core/persistence/library_store_provider.dart';
import 'package:universal_doc_reader/core/persistence/local_library_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('App loads', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    SharedPreferences.setMockInitialValues({});
    final store = await LocalLibraryStore.open();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryStoreProvider.overrideWithValue(store),
        ],
        child: const DocReaderApp(),
      ),
    );
    await tester.pump();
    expect(find.text('Universal Reader'), findsOneWidget);
  });
}

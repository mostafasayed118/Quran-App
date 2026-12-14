import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/main.dart' as app;

import 'wait_helpers.dart';

export 'wait_helpers.dart';

/// Boots the real app (one `app.main()` per test process) and waits - bounded -
/// for the home feature grid to render.
Future<void> bootApp(WidgetTester tester) async {
  await app.main();
  await waitFor(
    tester,
    find.text('القرآن الكريم'),
    timeout: const Duration(seconds: 30),
    label: 'home feature grid (bootApp)',
  );
}

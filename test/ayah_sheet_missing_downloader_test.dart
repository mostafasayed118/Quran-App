// F19 (2026-12-07 audit): the ayah sheet resolved PackDownloader through the
// locator with no guard, so a boot without the library registration threw in
// initState. It must degrade to the localized error pane instead.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/widgets/loading_and_error_views.dart';
import 'package:quran_yahdi/features/library/presentation/ayah_sheet/library_sheet.dart';

import 'support/host.dart';

void main() {
  testWidgets('a missing downloader shows the error pane, never throws', (
    tester,
  ) async {
    await pumpAppHost(
      tester,
      settle: false,
      home: const Scaffold(
        body: AyahSheet(surahId: 1, surahName: 'الفاتحة', ayah: 1),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorView), findsOneWidget);
  });
}

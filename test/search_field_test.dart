// F08 (2026-12-07 audit): two search screens hand-rolled their own TextField
// instead of the shared SearchField, so the app showed two search looks.
// The shared field must carry the affordances those screens needed.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/widgets/search_field.dart';

import 'support/host.dart';

void main() {
  testWidgets('clear and submit affordances work through the shared field', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var cleared = 0;
    String? submitted;

    await pumpAppHost(
      tester,
      settle: false,
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => SearchField(
            controller: controller,
            hint: 'بحث',
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            clearTooltip: 'مسح',
            onClear: () {
              cleared++;
              controller.clear();
              setState(() {});
            },
            onSubmitted: (value) => submitted = value,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.clear), findsNothing);

    await tester.enterText(find.byType(TextField), 'صبر');
    await tester.pump();
    expect(find.byIcon(Icons.clear), findsOneWidget);

    await tester.tap(find.byIcon(Icons.clear));
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(cleared, 1);
    expect(find.byIcon(Icons.clear), findsNothing);

    await tester.enterText(find.byType(TextField), 'رحمة');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(submitted, 'رحمة');
  });
}

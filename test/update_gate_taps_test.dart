import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/features/update/presentation/update_gate_screen.dart';

import 'support/host.dart';

void main() {
  testWidgets('Later runs the ack callback and pops back to the caller', (
    tester,
  ) async {
    var laterCalls = 0;
    await tester.pumpWidget(
      appShell(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => UpdateGateScreen(
                      mandatory: false,
                      onOpenStore: () async => true,
                      onLater: () async => laterCalls++,
                    ),
                  ),
                ),
                child: const Text('open-gate'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    await tester.tap(find.text('open-gate'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
    expect(find.text('يتوفر تحديث'), findsWidgets);

    await tester.tap(find.text('لاحقاً'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(laterCalls, 1);
    expect(find.text('open-gate'), findsOneWidget);
  });

  testWidgets('a refused store open surfaces the unavailable toast', (
    tester,
  ) async {
    await tester.pumpWidget(
      appShell(
        home: UpdateGateScreen(mandatory: true, onOpenStore: () async => false),
      ),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    await tester.tap(find.text('حدّث الآن'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(
      find.text(
        'تعذر فتح المتجر. يمكنك التحديث من صفحة التطبيق على متجر Play.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('an accepted store open shows no toast', (tester) async {
    var opens = 0;
    await tester.pumpWidget(
      appShell(
        home: UpdateGateScreen(
          mandatory: true,
          onOpenStore: () async {
            opens++;
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    await tester.tap(find.text('حدّث الآن'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(opens, 1);
    expect(
      find.text(
        'تعذر فتح المتجر. يمكنك التحديث من صفحة التطبيق على متجر Play.',
      ),
      findsNothing,
    );
  });
}

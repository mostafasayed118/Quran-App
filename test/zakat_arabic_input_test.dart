import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/features/zakat/data/zakat_calculator.dart';
import 'package:quran_yahdi/features/zakat/presentation/zakat_cubit.dart';
import 'package:quran_yahdi/features/zakat/presentation/zakat_screen.dart';

import 'support/host.dart';

void main() {
  group('parseDecimal accepts Arabic keyboard input', () {
    test('Arabic-Indic digits map to their western values', () {
      expect(parseDecimal('١٢٣'), 123);
      expect(parseDecimal('٢٥٠'), 250);
      expect(parseDecimal('٠'), 0);
    });

    test('Arabic decimal and thousands separators are honored', () {
      expect(parseDecimal('١٢٣٫٥'), 123.5);
      expect(parseDecimal('١٬٢٣٤٫٥'), 1234.5);
    });

    test('mixed western and Arabic-Indic digits still parse', () {
      expect(parseDecimal('1٢3'), 123);
    });
  });

  testWidgets('Arabic-Indic entry drives the live verdict and amount', (
    tester,
  ) async {
    final cubit = ZakatCubit();
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<ZakatCubit>.value(
        value: cubit,
        child: appShell(home: const ZakatScreen()),
      ),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'سعر جرام الفضة'),
      '١',
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'النقد المعروض'),
      '١٠٠٠',
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('الزكاة الواجبة'), findsOneWidget);
    expect(find.textContaining('٢٥'), findsOneWidget);
  });
}

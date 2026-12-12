import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/theme/app_theme.dart';
import 'package:quran_yahdi/features/hijri/data/hijri_service.dart';
import 'package:quran_yahdi/features/hijri/presentation/hijri_cubit.dart';
import 'package:quran_yahdi/features/hijri/presentation/hijri_screen.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

import 'support/host.dart';

void main() {
  // Worst-case month pinned through the cubit clock seam: Hijri 1448-12
  // has 30 days starting on a Friday (Saturday-first offset 6), the only
  // shape that needs six week rows, so the result cannot drift with the
  // calendar date the suite happens to run on.
  final worstCaseDay = DateTime(2027, 5, 15);

  Future<void> pumpScaledGrid(
    WidgetTester tester,
    HijriCubit cubit,
    double width,
  ) async {
    // Tall viewport on purpose: at phone height the six-row grid falls
    // past the ListView cache extent at textScale 2.0 and its cells are
    // never built, which would let the overflow escape unnoticed.
    tester.view.physicalSize = Size(width, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await cubit.start();
    await tester.pumpWidget(
      BlocProvider<HijriCubit>.value(
        value: cubit,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2.0)),
            child: child!,
          ),
          home: const HijriScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
  }

  testWidgets('grid renders today with a dual label; jump chip highlights', (
    tester,
  ) async {
    final cubit = HijriCubit(service: HijriService());
    addTearDown(cubit.close);
    await cubit.start();
    await tester.pumpWidget(
      BlocProvider<HijriCubit>.value(
        value: cubit,
        child: appShell(home: const HijriScreen()),
      ),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.byTooltip('اليوم'), findsOneWidget);
    expect(find.textContaining('الشهر'), findsOneWidget);
    expect(find.textContaining('١٥'), findsAtLeastNWidgets(1));
  });

  testWidgets('320 dp at textScale 2.0 survives the month grid', (
    tester,
  ) async {
    final cubit = HijriCubit(
      service: HijriService(),
      clock: () => worstCaseDay,
    );
    addTearDown(cubit.close);

    await pumpScaledGrid(tester, cubit, 320);

    expect(tester.takeException(), isNull);
    expect(find.byTooltip('اليوم'), findsOneWidget);
  });

  testWidgets('360 dp at textScale 2.0 survives the month grid', (
    tester,
  ) async {
    final cubit = HijriCubit(
      service: HijriService(),
      clock: () => worstCaseDay,
    );
    addTearDown(cubit.close);

    await pumpScaledGrid(tester, cubit, 360);

    expect(tester.takeException(), isNull);
    expect(find.byTooltip('اليوم'), findsOneWidget);
  });
}

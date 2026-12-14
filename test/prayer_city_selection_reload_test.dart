import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/utils/app_routes.dart';
import 'package:quran_yahdi/features/prayer/data/city_repository.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_cubit.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_screen.dart';

import 'support/fakes.dart';
import 'support/host.dart';
import 'support/prayer_fixtures.dart' show FakePrayerTimeService;
import 'support/test_db.dart';

/// Regression for the MP17 CI failure: the picker commits the selection
/// but the pop result never reaches the times screen reload (diagnostics
/// on CI run 49417243117 showed the picker gone with the screen still in
/// the no-city state). The committed selection alone must reload the
/// times screen, without depending on the navigation result.
void main() {
  testWidgets(
    'a committed city selection reloads the times screen even when the '
    'picker pops without a result',
    (tester) async {
      final db = newTestDb();
      final repo = CityRepository(
        db: db,
        loader: () async => [cairoCity.toJson()],
      );
      final cubit = PrayerTimesCubit(
        prayer: FakePrayerTimeService(),
        city: repo,
        cityChanges: repo.changes,
      );
      addTearDown(cubit.close);
      await cubit.start();

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => BlocProvider<PrayerTimesCubit>.value(
              value: cubit,
              child: const PrayerTimesScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.cityPicker,
            builder: (_, _) => Scaffold(
              body: Center(
                child: Builder(
                  builder: (context) => TextButton(
                    onPressed: () async {
                      await repo.select(cairoCity);
                      if (context.mounted) context.pop();
                    },
                    child: const Text('stub-pick-no-result'),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(routedAppShell(router: router));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 10),
      );
      expect(find.text('اختر مدينتك'), findsOneWidget);

      await tester.tap(find.text('اختر مدينتك'));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 10),
      );
      expect(find.text('stub-pick-no-result'), findsOneWidget);

      await tester.tap(find.text('stub-pick-no-result'));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 10),
      );

      expect(find.text('stub-pick-no-result'), findsNothing);
      expect(find.text('القاهرة'), findsOneWidget);
      expect(find.text('فجر'), findsOneWidget);
    },
  );
}

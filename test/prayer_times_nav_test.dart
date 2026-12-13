import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/utils/app_routes.dart';
import 'package:quran_yahdi/features/prayer/data/city_repository.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_cubit.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_screen.dart';

import 'support/fakes.dart';
import 'support/host.dart';
import 'support/prayer_fixtures.dart' show FakePrayerTimeService;
import 'support/test_db.dart';

void main() {
  late AppDatabase db;
  late CityRepository repo;
  late FakePrayerTimeService fake;

  setUp(() {
    db = newTestDb();
    repo = CityRepository(db: db, loader: () async => [cairoCity.toJson()]);
    fake = FakePrayerTimeService();
  });

  Future<PrayerTimesCubit> startedCubit() async {
    final cubit = PrayerTimesCubit(prayer: fake, city: repo);
    addTearDown(cubit.close);
    await cubit.start();
    return cubit;
  }

  Future<void> pumpRouted(WidgetTester tester, PrayerTimesCubit cubit) async {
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
                    if (context.mounted) context.pop(true);
                  },
                  child: const Text('stub-pick-done'),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.prayerSettings,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('stub-settings'))),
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
  }

  testWidgets('the tune action opens the prayer settings route', (
    tester,
  ) async {
    await repo.select(cairoCity);
    final cubit = await startedCubit();
    await pumpRouted(tester, cubit);

    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('stub-settings'), findsOneWidget);
  });

  testWidgets('picking a city reloads the times in place', (tester) async {
    final cubit = await startedCubit();
    await pumpRouted(tester, cubit);
    expect(find.text('اختر مدينتك'), findsOneWidget);

    await tester.tap(find.text('اختر مدينتك'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
    expect(find.text('stub-pick-done'), findsOneWidget);

    await tester.tap(find.text('stub-pick-done'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('stub-pick-done'), findsNothing);
    expect(find.text('القاهرة'), findsOneWidget);
    expect(find.text('فجر'), findsOneWidget);
  });

  testWidgets('the error pane retry reloads into the ready times', (
    tester,
  ) async {
    await repo.select(cairoCity);
    fake.throwOnNext = true;
    final cubit = await startedCubit();
    await pumpRouted(tester, cubit);
    expect(find.text('أعِد المحاولة'), findsOneWidget);

    fake.throwOnNext = false;
    await tester.tap(find.text('أعِد المحاولة'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('فجر'), findsOneWidget);
  });
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/routing/route_cubit_scope.dart';
import 'package:quran_yahdi/core/utils/app_routes.dart';
import 'package:quran_yahdi/features/prayer/data/city_repository.dart';
import 'package:quran_yahdi/features/prayer/presentation/city_picker/city_picker_cubit.dart';
import 'package:quran_yahdi/features/prayer/presentation/city_picker/city_picker_screen.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_cubit.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_screen.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_state.dart';

import 'support/fakes.dart';
import 'support/host.dart';
import 'support/prayer_fixtures.dart' show FakePrayerTimeService;
import 'support/test_db.dart';

const _alexandria = City(
  id: 'alexandria',
  nameAr: 'الإسكندرية',
  nameEn: 'Alexandria',
  lat: 31.2001,
  lng: 29.9187,
);

void main() {
  testWidgets(
    'shell-hosted times screen reloads after the post-shell picker pops',
    (tester) async {
      final db = newTestDb();
      final repo = CityRepository(
        db: db,
        loader: () async => [_alexandria.toJson(), cairoCity.toJson()],
      );
      final fake = FakePrayerTimeService();
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          ShellRoute(
            builder: (_, _, child) => child,
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => Scaffold(
                  body: Center(
                    child: Builder(
                      builder: (context) => TextButton(
                        onPressed: () => context.push(AppRoutes.prayerTimes),
                        child: const Text('go-prayer'),
                      ),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: AppRoutes.prayerTimes,
                builder: (_, _) => RouteCubitScope<PrayerTimesCubit>(
                  create: () => PrayerTimesCubit(prayer: fake, city: repo),
                  identity: AppRoutes.prayerTimes,
                  start: (cubit) => cubit.start(),
                  child: const PrayerTimesScreen(),
                ),
              ),
            ],
          ),
          GoRoute(
            path: AppRoutes.cityPicker,
            builder: (_, _) => RouteCubitScope<CityPickerCubit>(
              create: () => CityPickerCubit(cityRepo: repo),
              identity: AppRoutes.cityPicker,
              start: (cubit) => cubit.start(),
              child: const CityPickerScreen(),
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
      await tester.tap(find.text('go-prayer'));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 10),
      );
      expect(find.text('اختر مدينتك'), findsWidgets);

      await tester.tap(find.text('اختر مدينتك').first);
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 10),
      );
      expect(find.byType(TextField), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'الإسكندرية');
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 10),
      );

      final tile = find.widgetWithText(ListTile, 'الإسكندرية');
      expect(tile, findsWidgets);
      await tester.ensureVisible(tile.first);
      await tester.pump();
      await tester.tap(tile.first);
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 10),
      );

      final selected = await repo.selectedCity();
      final context = tester.element(find.byType(PrayerTimesScreen));
      final cubit = context.read<PrayerTimesCubit>();
      expect(selected?.id, 'alexandria');
      expect(cubit.isClosed, isFalse);
      expect(cubit.state, isA<PrayerTimesReady>());
      expect((cubit.state as PrayerTimesReady).city?.id, 'alexandria');
      expect(find.text('فجر'), findsOneWidget);
      expect(find.text('الإسكندرية'), findsWidgets);
    },
  );
}

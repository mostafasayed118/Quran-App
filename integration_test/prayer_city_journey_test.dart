import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/app/di/injector.dart';
import 'package:quran_yahdi/app/onboarding_gate.dart';
import 'package:quran_yahdi/features/prayer/data/city_repository.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_cubit.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_screen.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_state.dart';

import 'app_harness.dart';

// Arabic UI copy pinned from lib/l10n/app_ar.arb and the prayer surface.
const String prayerTile = 'مواقيت الصلاة';
const String fajrLabel = 'فجر';
const String selectCity = 'اختر مدينتك';
const String cityQuery = 'الإسكندرية';
const String cityName = 'الإسكندرية';
const String homeQuranTile = 'القرآن الكريم';

/// Failure diagnostics for the selection path (MP17): prints the stored
/// settings value, the repository's selected city and the times cubit's
/// state, so a timeout shows whether the write landed and whether the
/// visible cubit ever reloaded. Diagnostics only; never throws.
Future<void> dumpSelectionState(WidgetTester tester, String tag) async {
  try {
    final repo = getIt<CityRepository>();
    final stored = await repo.selectedCityJson();
    final selectedId = (await repo.selectedCity())?.id;
    var cubitInfo = 'no PrayerTimesScreen element';
    final screens = find.byType(PrayerTimesScreen);
    if (screens.evaluate().isNotEmpty) {
      final cubit = tester.element(screens.first).read<PrayerTimesCubit>();
      cubitInfo = 'closed=${cubit.isClosed} state=${cubit.state.runtimeType}';
      final state = cubit.state;
      if (state is PrayerTimesReady) {
        cubitInfo +=
            ' cityId=${state.city?.id} entries=${state.entries.length}';
      }
    }
    debugPrint(
      '[prayer-journey] selection-diag $tag stored=$stored '
      'selectedId=$selectedId $cubitInfo',
    );
  } on Object catch (error) {
    debugPrint('[prayer-journey] selection-diag $tag failed: $error');
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'pick Alexandria offline from the city picker and see it on the times screen',
    (tester) async {
      final journeyStopwatch = Stopwatch()..start();
      void step(String name) => debugPrint(
        '[prayer-journey] $name at ${journeyStopwatch.elapsedMilliseconds}ms',
      );

      await bootApp(tester);
      step('booted');
      // CI starts from a fresh install: complete the first-run gate so the
      // journey reaches the feature it exercises (the gate is app state,
      // not the behavior under test).
      await getIt<OnboardingGate>().complete();
      step('onboarding completed');

      // Home → «مواقيت الصلاة» tile.
      await tester.tap(find.text(prayerTile));
      step('prayer tile tapped');
      // No gone-wait on the home tile: the shell's bottom nav keeps a
      // «القرآن الكريم» tab label on every route, so that finder never clears.
      // The waitForAny below is the actual settle check for this screen.

      // Screen settles in either form: a city is already set (prayer rows
      // including «فجر») or no city yet (empty state + pick-city action).
      final settledIndex = await waitForAny(tester, [
        find.text(fajrLabel),
        find.text(selectCity),
      ], label: 'prayer screen settle (Fajr rows or pick-city empty state)');
      step(
        'prayer screen settled, branch index $settledIndex (0 city set, 1 empty state)',
      );

      // Open the city picker via whichever affordance this device shows:
      // the city card's edit icon (city set) or the empty-state button.
      final editButton = find.byTooltip(selectCity);
      if (editButton.evaluate().isNotEmpty) {
        await tester.tap(editButton.first);
      } else {
        await tester.tap(find.text(selectCity).first);
      }
      step('city picker open tapped');

      // City picker → search «الإسكندرية» → select the result (bundled
      // cities, fully offline).
      await waitFor(
        tester,
        find.byType(TextField),
        label: 'city picker search field',
      );
      step('search field shown');
      await tester.enterText(find.byType(TextField), cityQuery);
      await tester.pump(const Duration(milliseconds: 300));
      step('search query entered');
      final alexandriaTile = find.widgetWithText(ListTile, cityName);
      await waitFor(tester, alexandriaTile, label: 'Alexandria result tile');
      step('Alexandria tile found');
      await tester.ensureVisible(alexandriaTile.first);
      // One settle frame so the tap hit-test uses the tile rect after the
      // scroll, not a rect captured mid-scroll.
      await tester.pump();
      step('Alexandria tile visible');
      await tester.tap(alexandriaTile.first);
      step('Alexandria tile tapped');

      // The picker must actually dismiss (its search field leaves the tree)
      // before the times screen can answer; waiting on that real condition
      // separates a missed tap or failed persist from a slow reload, and a
      // timeout here dumps the still-visible picker texts as diagnostics.
      await waitForGone(
        tester,
        find.byType(TextField),
        label: 'city picker dismissed after Alexandria tap (search field gone)',
      );
      step('city picker dismissed');
      await dumpSelectionState(tester, 'after-dismiss');

      // Back on the times screen: the persisted city and a prayer label show.
      try {
        await waitFor(
          tester,
          find.text(fajrLabel),
          label: 'Fajr label on times screen',
        );
      } on TestFailure {
        await dumpSelectionState(tester, 'at-fajr-timeout');
        rethrow;
      }
      step('Fajr label visible');
      await waitFor(
        tester,
        find.text(cityName),
        label: 'selected city name on times screen',
      );
      step('city name visible');
      expect(find.text(cityName), findsWidgets);
    },
  );
}

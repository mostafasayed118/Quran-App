import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/onboarding_status.dart';
import 'package:quran_yahdi/core/domain/prayer_config.dart';
import 'package:quran_yahdi/core/domain/reminders.dart';
import 'package:quran_yahdi/core/theme/app_theme.dart';
import 'package:quran_yahdi/core/utils/app_routes.dart';
import 'package:quran_yahdi/features/onboarding/presentation/onboarding_cubit.dart';
import 'package:quran_yahdi/features/onboarding/presentation/onboarding_screen.dart';
import 'package:quran_yahdi/features/onboarding/presentation/onboarding_state.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

const _cairo = City(
  id: 'eg-cairo',
  nameAr: 'القاهرة',
  nameEn: 'Cairo',
  lat: 30.0444,
  lng: 31.2357,
);
const _giza = City(
  id: 'eg-giza',
  nameAr: 'الجيزة',
  nameEn: 'Giza',
  lat: 30.0131,
  lng: 31.2089,
);
const _alexandria = City(
  id: 'eg-alexandria',
  nameAr: 'الإسكندرية',
  nameEn: 'Alexandria',
  lat: 31.2001,
  lng: 29.9187,
);
const _mansoura = City(
  id: 'eg-mansoura',
  nameAr: 'المنصورة',
  nameEn: 'Mansoura',
  lat: 31.0409,
  lng: 31.3785,
);

/// A catalog-backed fake: presets are the first three entries, search filters
/// the same catalog, and selection persists into [selected].
class _CatalogCity implements CitySource {
  _CatalogCity(this.catalog);

  final List<City> catalog;
  City? selected;

  @override
  Future<City?> selectedCity() async => selected;

  @override
  Future<void> select(City value) async {
    selected = value;
  }

  @override
  Future<List<City>> search(String query) async {
    final q = query.trim().toLowerCase();
    return [
      for (final city in catalog)
        if (city.nameEn.toLowerCase().contains(q) || city.nameAr.contains(q))
          city,
    ];
  }

  @override
  Future<List<City>> presets() async => catalog.take(3).toList();
}

class _Status implements OnboardingStatusSource {
  bool completed = false;

  @override
  Future<bool> isCompleted() async => completed;

  @override
  Future<void> markCompleted() async {
    completed = true;
  }
}

class _Scheduler implements ReminderSchedulerPort {
  @override
  Future<bool> ensurePermissions() async => true;

  @override
  Future<bool> ensureExactAlarms() async => true;

  @override
  Future<void> scheduleAll(List<ScheduledReminder> reminders) async {}
}

class _Config implements PrayerConfigSource {
  PrayerConfig config = PrayerConfig.egyptian;

  @override
  PrayerConfig get current => config;

  @override
  Stream<PrayerConfig> get changes => const Stream<PrayerConfig>.empty();

  @override
  Future<PrayerConfig> load() async => config;

  @override
  Future<void> save(PrayerConfig value) async {
    config = value;
  }
}

Widget _host({required Widget home}) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      GoRoute(
        path: AppRoutes.onboardingCity,
        builder: (_, _) => const Scaffold(body: Text('city-picker')),
      ),
    ],
  );
  return MaterialApp.router(
    routerConfig: router,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    theme: AppTheme.light,
  );
}

Future<void> _pump(WidgetTester tester, OnboardingCubit cubit) async {
  await tester.pumpWidget(
    _host(
      home: BlocProvider<OnboardingCubit>.value(
        value: cubit,
        child: const OnboardingScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 10),
  );
}

Future<void> _openSetup(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('متابعة'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.text('متابعة'));
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 10),
  );
  await tester.tap(find.text('متابعة'));
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 10),
  );
}

OnboardingCubit _cubit(_CatalogCity city) {
  return OnboardingCubit(
    city: city,
    status: _Status(),
    reminders: _Scheduler(),
    prayerConfig: _Config(),
  );
}

void main() {
  testWidgets('preset chips render and a chip tap persists the city', (
    tester,
  ) async {
    final city = _CatalogCity([_cairo, _giza, _alexandria, _mansoura]);
    final cubit = _cubit(city);
    addTearDown(cubit.close);
    await cubit.start();

    await _pump(tester, cubit);
    await _openSetup(tester);

    expect(find.text('الجيزة'), findsOneWidget);
    expect(find.text('القاهرة'), findsOneWidget);

    await tester.tap(find.text('الجيزة'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(city.selected?.id, 'eg-giza');
    expect(find.text('المدينة: الجيزة'), findsOneWidget);
    final state = cubit.state;
    expect(state, isA<OnboardingReady>());
    expect((state as OnboardingReady).citySelected, isTrue);
  });

  testWidgets('inline search filters the catalog and a result tap selects', (
    tester,
  ) async {
    final city = _CatalogCity([_cairo, _giza, _alexandria, _mansoura]);
    final cubit = _cubit(city);
    addTearDown(cubit.close);
    await cubit.start();

    await _pump(tester, cubit);
    await _openSetup(tester);

    await tester.enterText(find.byType(TextField), 'Mans');
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('المنصورة'), findsOneWidget);

    await tester.tap(find.text('المنصورة'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(city.selected?.id, 'eg-mansoura');
    expect(find.text('المدينة: المنصورة'), findsOneWidget);
  });
}

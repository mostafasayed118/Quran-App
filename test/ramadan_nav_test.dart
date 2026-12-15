import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/prayer_times.dart';
import 'package:quran_yahdi/core/domain/ramadan_calendar.dart';
import 'package:quran_yahdi/core/utils/app_routes.dart';
import 'package:quran_yahdi/features/ramadan/presentation/ramadan_cubit.dart';
import 'package:quran_yahdi/features/ramadan/presentation/ramadan_screen.dart';

import 'support/host.dart';

const _cairo = City(
  id: 'cairo',
  nameAr: 'القاهرة',
  nameEn: 'Cairo',
  lat: 30.0444,
  lng: 31.2357,
);

class _City implements CitySource {
  @override
  Future<List<City>> search(String query) async => const [];

  @override
  Future<List<City>> presets() async => const [];

  _City(this.current);

  City? current;

  @override
  Future<City?> selectedCity() async => current;

  @override
  Future<void> select(City city) async => current = city;
}

class _Prayer implements PrayerTimesPort {
  @override
  List<PrayerChoice> today(CityCoordinates c, DateTime day) => [
    PrayerChoice(PrayerName.fajr, DateTime(day.year, day.month, day.day, 5)),
    PrayerChoice(
      PrayerName.sunrise,
      DateTime(day.year, day.month, day.day, 6, 20),
    ),
    PrayerChoice(PrayerName.dhuhr, DateTime(day.year, day.month, day.day, 12)),
    PrayerChoice(PrayerName.asr, DateTime(day.year, day.month, day.day, 15)),
    PrayerChoice(
      PrayerName.maghrib,
      DateTime(day.year, day.month, day.day, 18),
    ),
    PrayerChoice(
      PrayerName.isha,
      DateTime(day.year, day.month, day.day, 19, 30),
    ),
  ];

  @override
  PrayerChoice nextPrayer(CityCoordinates c, DateTime whenLocal) =>
      today(c, whenLocal).first;
}

class _Calendar implements RamadanCalendar {
  @override
  ({int year, int month, int day}) hijriDate(DateTime date) =>
      (year: 1448, month: 9, day: 3);

  @override
  DateTime gregorianDate(int year, int month, int day) =>
      DateTime(2027, 2, 18 + day - 1);

  @override
  int daysInMonth(int year, int month) => 30;

  @override
  String monthName(int year, int month) => 'رمضان';
}

void main() {
  Future<void> pumpRouted(
    WidgetTester tester,
    RamadanCubit cubit,
    _City city,
  ) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => BlocProvider<RamadanCubit>.value(
            value: cubit,
            child: const RamadanScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.qada,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('stub-qada'))),
        ),
        GoRoute(
          path: AppRoutes.cityPicker,
          builder: (_, _) => Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    await city.select(_cairo);
                    if (context.mounted) context.pop(true);
                  },
                  child: const Text('stub-pick'),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.binding.setSurfaceSize(const Size(360, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(routedAppShell(router: router));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
  }

  RamadanCubit cubitFor(_City city) {
    final cubit = RamadanCubit(
      city: city,
      prayer: _Prayer(),
      calendar: _Calendar(),
      clock: () => DateTime(2027, 2, 20),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  testWidgets('the qada action opens the qada route', (tester) async {
    final city = _City(_cairo);
    final cubit = cubitFor(city);
    await cubit.start();
    await pumpRouted(tester, cubit, city);

    await tester.tap(find.byIcon(Icons.event_busy));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('stub-qada'), findsOneWidget);
  });

  testWidgets('picking a city reloads the month in place', (tester) async {
    final city = _City(null);
    final cubit = cubitFor(city);
    await cubit.start();
    await pumpRouted(tester, cubit, city);
    expect(find.text('اختر مدينتك'), findsOneWidget);

    await tester.tap(find.text('اختر مدينتك'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
    expect(find.text('stub-pick'), findsOneWidget);

    await tester.tap(find.text('stub-pick'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('stub-pick'), findsNothing);
    expect(find.text('رمضان ١٤٤٨'), findsOneWidget);
  });
}

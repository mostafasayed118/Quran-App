import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/prayer_times.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_month/prayer_month_cubit.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_month/prayer_month_screen.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_month/prayer_month_state.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

import 'support/host.dart';

class _City implements CitySource {
  @override
  Future<List<City>> search(String query) async => const [];

  @override
  Future<List<City>> presets() async => const [];

  const _City();

  @override
  Future<City?> selectedCity() async => const City(
    id: 'cairo',
    nameAr: 'القاهرة',
    nameEn: 'Cairo',
    lat: 30.0444,
    lng: 31.2357,
  );

  @override
  Future<void> select(City city) async {}
}

class _NoCity implements CitySource {
  @override
  Future<List<City>> search(String query) async => const [];

  @override
  Future<List<City>> presets() async => const [];

  const _NoCity();

  @override
  Future<City?> selectedCity() async => null;

  @override
  Future<void> select(City city) async {}
}

class _ThrowingCity implements CitySource {
  @override
  Future<List<City>> search(String query) async => const [];

  @override
  Future<List<City>> presets() async => const [];

  const _ThrowingCity();

  @override
  Future<City?> selectedCity() async => throw StateError('city lookup failed');

  @override
  Future<void> select(City city) async {}
}

class _Prayer implements PrayerTimesPort {
  @override
  List<PrayerChoice> today(CityCoordinates c, DateTime dayLocal) => [
    PrayerChoice(
      PrayerName.fajr,
      DateTime(dayLocal.year, dayLocal.month, dayLocal.day, 5),
    ),
    PrayerChoice(
      PrayerName.dhuhr,
      DateTime(dayLocal.year, dayLocal.month, dayLocal.day, 12),
    ),
    PrayerChoice(
      PrayerName.asr,
      DateTime(dayLocal.year, dayLocal.month, dayLocal.day, 15),
    ),
    PrayerChoice(
      PrayerName.maghrib,
      DateTime(dayLocal.year, dayLocal.month, dayLocal.day, 17, 30),
    ),
    PrayerChoice(
      PrayerName.isha,
      DateTime(dayLocal.year, dayLocal.month, dayLocal.day, 19),
    ),
  ];

  @override
  PrayerChoice nextPrayer(CityCoordinates c, DateTime whenLocal) =>
      PrayerChoice(PrayerName.fajr, whenLocal.add(const Duration(hours: 1)));
}

void main() {
  testWidgets('the shared timetable carries the month, city and times', (
    tester,
  ) async {
    late AppLocalizations loc;
    late MaterialLocalizations material;
    await pumpAppHost(
      tester,
      home: Builder(
        builder: (context) {
          loc = AppLocalizations.of(context);
          material = MaterialLocalizations.of(context);
          return const SizedBox.shrink();
        },
      ),
    );

    final text = monthTimetableText(
      loc: loc,
      material: material,
      cityName: 'القاهرة',
      year: 2026,
      month: 11,
      days: [
        PrayerMonthDay(
          date: DateTime(2026, 11, 1),
          prayers: [
            PrayerChoice(PrayerName.fajr, DateTime(2026, 11, 1, 5)),
            PrayerChoice(PrayerName.dhuhr, DateTime(2026, 11, 1, 12)),
          ],
        ),
      ],
    );

    expect(text, contains('جدول الشهر'));
    expect(text, contains('القاهرة'));
    expect(text, contains('نوفمبر'));
    expect(text, contains('فجر'));
    expect(text, contains('٠٥:٠٠'));
  });

  test('canShareMonth is true only for a ready city with days', () {
    const city = City(
      id: 'cairo',
      nameAr: 'القاهرة',
      nameEn: 'Cairo',
      lat: 30.0444,
      lng: 31.2357,
    );
    final day = PrayerMonthDay(
      date: DateTime(2026, 11, 1),
      prayers: [PrayerChoice(PrayerName.fajr, DateTime(2026, 11, 1, 5))],
    );

    expect(canShareMonth(const PrayerMonthState.loading()), isFalse);
    expect(canShareMonth(const PrayerMonthState.failed()), isFalse);
    expect(
      canShareMonth(PrayerMonthState.ready(year: 2026, month: 11, days: [day])),
      isFalse,
      reason: 'no city means nothing to share',
    );
    expect(
      canShareMonth(
        const PrayerMonthState.ready(city: city, year: 2026, month: 11),
      ),
      isFalse,
      reason: 'empty days means nothing to share',
    );
    expect(
      canShareMonth(
        PrayerMonthState.ready(city: city, year: 2026, month: 11, days: [day]),
      ),
      isTrue,
    );
  });

  testWidgets('the month app bar exposes the share action', (tester) async {
    final cubit = PrayerMonthCubit(
      city: const _City(),
      prayer: _Prayer(),
      clock: () => DateTime(2026, 11, 15),
    );
    addTearDown(cubit.close);
    await cubit.start();

    await pumpAppHost(
      tester,
      home: BlocProvider<PrayerMonthCubit>.value(
        value: cubit,
        child: const PrayerMonthScreen(),
      ),
    );

    expect(find.byTooltip('مشاركة الجدول'), findsOneWidget);
    expect(find.byIcon(Icons.share_outlined), findsOneWidget);
    final share = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('مشاركة الجدول'),
        matching: find.byType(IconButton),
      ),
    );
    expect(share.onPressed, isNotNull, reason: 'a ready month can be shared');
  });

  testWidgets('share stays disabled while loading', (tester) async {
    final cubit = PrayerMonthCubit(
      city: const _City(),
      prayer: _Prayer(),
      clock: () => DateTime(2026, 11, 15),
    );
    addTearDown(cubit.close);

    // Bounded pump: the loading view animates forever, so settling times out.
    await pumpAppHost(
      tester,
      settle: false,
      home: BlocProvider<PrayerMonthCubit>.value(
        value: cubit,
        child: const PrayerMonthScreen(),
      ),
    );
    await tester.pump();

    final share = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('مشاركة الجدول'),
        matching: find.byType(IconButton),
      ),
    );
    expect(share.onPressed, isNull);
  });

  testWidgets('share stays disabled after a failed load', (tester) async {
    final cubit = PrayerMonthCubit(
      city: const _ThrowingCity(),
      prayer: _Prayer(),
      clock: () => DateTime(2026, 11, 15),
    );
    addTearDown(cubit.close);
    await cubit.start();

    await pumpAppHost(
      tester,
      home: BlocProvider<PrayerMonthCubit>.value(
        value: cubit,
        child: const PrayerMonthScreen(),
      ),
    );

    final share = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('مشاركة الجدول'),
        matching: find.byType(IconButton),
      ),
    );
    expect(share.onPressed, isNull);
  });

  testWidgets('share stays disabled with no city selected', (tester) async {
    final cubit = PrayerMonthCubit(
      city: const _NoCity(),
      prayer: _Prayer(),
      clock: () => DateTime(2026, 11, 15),
    );
    addTearDown(cubit.close);
    await cubit.start();

    await pumpAppHost(
      tester,
      home: BlocProvider<PrayerMonthCubit>.value(
        value: cubit,
        child: const PrayerMonthScreen(),
      ),
    );

    final share = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('مشاركة الجدول'),
        matching: find.byType(IconButton),
      ),
    );
    expect(share.onPressed, isNull);
  });
}

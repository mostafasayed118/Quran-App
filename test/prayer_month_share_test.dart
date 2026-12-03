import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/prayer_times.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_month/prayer_month_cubit.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_month/prayer_month_screen.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_month/prayer_month_state.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

import 'support/host.dart';

class _City implements CitySource {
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
  });
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/prayer_config.dart';
import 'package:quran_yahdi/core/domain/prayer_times.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_cubit.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_state.dart';

class _FakeCity implements CitySource {
  @override
  Future<List<City>> search(String query) async => const [];

  @override
  Future<List<City>> presets() async => const [];

  int reads = 0;

  static const city = City(
    id: 'cairo',
    nameAr: 'القاهرة',
    nameEn: 'Cairo',
    lat: 30.04,
    lng: 31.23,
    timezone: 'UTC',
  );

  @override
  Future<City?> selectedCity() async {
    reads++;
    return city;
  }

  @override
  Future<void> select(City c) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Scripted day: six choices on [day]; the next prayer is whatever the
/// most recent [nextFor] call set.
class _FakePrayer implements PrayerTimesPort {
  PrayerChoice Function(DateTime when)? nextFor;

  List<PrayerChoice> _day(DateTime day) => [
    PrayerChoice(
      PrayerName.fajr,
      DateTime.utc(day.year, day.month, day.day, 3),
    ),
    PrayerChoice(
      PrayerName.sunrise,
      DateTime.utc(day.year, day.month, day.day, 4, 30),
    ),
    PrayerChoice(
      PrayerName.dhuhr,
      DateTime.utc(day.year, day.month, day.day, 11),
    ),
    PrayerChoice(
      PrayerName.asr,
      DateTime.utc(day.year, day.month, day.day, 14),
    ),
    PrayerChoice(
      PrayerName.maghrib,
      DateTime.utc(day.year, day.month, day.day, 17),
    ),
    PrayerChoice(
      PrayerName.isha,
      DateTime.utc(day.year, day.month, day.day, 18, 30),
    ),
  ];

  @override
  List<PrayerChoice> today(CityCoordinates c, DateTime dayLocal) =>
      _day(dayLocal);

  @override
  PrayerChoice nextPrayer(CityCoordinates c, DateTime whenLocal) =>
      nextFor!(whenLocal);
}

void main() {
  test('a config change re-reads the city through the same cubit', () async {
    final changes = StreamController<PrayerConfig>();
    addTearDown(changes.close);
    final city = _FakeCity();
    final prayer = _FakePrayer()
      ..nextFor = (when) =>
          PrayerChoice(PrayerName.dhuhr, DateTime.utc(2026, 6, 1, 11));
    final cubit = PrayerTimesCubit(
      prayer: prayer,
      city: city,
      clock: () => DateTime.utc(2026, 6, 1, 9),
      configChanges: changes.stream,
    );
    addTearDown(cubit.close);
    await cubit.start();
    final afterStart = city.reads;

    changes.add(const PrayerConfig());
    await pumpEventQueue();
    await pumpEventQueue();

    expect(city.reads, greaterThan(afterStart));
  });

  test('day rollover in the countdown reloads the new day', () async {
    var now = DateTime.utc(2026, 6, 1, 9);
    final city = _FakeCity();
    final prayer = _FakePrayer()
      ..nextFor = (when) => PrayerChoice(
        PrayerName.dhuhr,
        DateTime.utc(when.year, when.month, when.day, 11),
      );
    final cubit = PrayerTimesCubit(
      prayer: prayer,
      city: city,
      clock: () => now,
    );
    addTearDown(cubit.close);
    await cubit.start();
    final afterStart = city.reads;

    now = DateTime.utc(2026, 6, 2, 9);
    cubit.refreshCountdown();
    await pumpEventQueue();
    await pumpEventQueue();

    expect(city.reads, greaterThan(afterStart));
    expect(cubit.state, isA<PrayerTimesReady>());
  });

  test(
    'after isha the tomorrow countdown ticks, then reloads when it passes',
    () async {
      var now = DateTime.utc(2026, 6, 1, 19);
      final city = _FakeCity();
      final prayer = _FakePrayer()
        ..nextFor = (when) => PrayerChoice(
          PrayerName.fajr,
          DateTime.utc(when.year, when.month, when.day + 1, 3),
        );
      final cubit = PrayerTimesCubit(
        prayer: prayer,
        city: city,
        clock: () => now,
      );
      addTearDown(cubit.close);
      await cubit.start();

      var ready = cubit.state as PrayerTimesReady;
      expect(ready.nextTomorrowName, PrayerName.fajr);
      final before = ready.nextTomorrowRemaining;

      now = DateTime.utc(2026, 6, 1, 19, 2);
      cubit.refreshCountdown();
      await pumpEventQueue();
      ready = cubit.state as PrayerTimesReady;
      expect(ready.nextTomorrowRemaining, isNotNull);
      expect(ready.nextTomorrowRemaining!.inMinutes, before!.inMinutes - 2);

      final readsBefore = city.reads;
      now = DateTime.utc(2026, 6, 2, 3, 1);
      cubit.refreshCountdown();
      await pumpEventQueue();
      await pumpEventQueue();
      expect(city.reads, greaterThan(readsBefore));
    },
  );
}

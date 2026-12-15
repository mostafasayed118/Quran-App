import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/prayer_config.dart';
import 'package:quran_yahdi/core/domain/prayer_times.dart';
import 'package:quran_yahdi/core/domain/pre_adhan_canceller.dart';
import 'package:quran_yahdi/core/domain/reminders.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_config/prayer_config_cubit.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_config/prayer_config_state.dart';

import 'support/fake_prayer_config_source.dart';

class _FakeCanceller implements PreAdhanCanceller {
  int calls = 0;

  @override
  Future<void> cancelPreAdhan() async {
    calls++;
  }
}

class _FakeCity implements CitySource {
  @override
  Future<List<City>> search(String query) async => const [];

  @override
  Future<List<City>> presets() async => const [];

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

class _FakePrayer implements PrayerTimesPort {
  @override
  List<PrayerChoice> today(CityCoordinates c, DateTime dayLocal) => const [];

  @override
  PrayerChoice nextPrayer(CityCoordinates c, DateTime whenLocal) =>
      PrayerChoice(PrayerName.fajr, whenLocal.add(const Duration(hours: 1)));
}

class _FakeScheduler implements ReminderSchedulerPort {
  int schedules = 0;

  @override
  Future<bool> ensurePermissions() async => true;

  @override
  Future<bool> ensureExactAlarms() async => true;

  @override
  Future<void> scheduleAll(List<ScheduledReminder> reminders) async {
    schedules++;
  }
}

class _FakeRescheduler implements ReminderRescheduler {
  int calls = 0;
  CitySource? seenCity;
  PrayerTimesPort? seenPrayer;
  ReminderSchedulerPort? seenScheduler;

  @override
  Future<void> reschedule({
    required CitySource city,
    required PrayerTimesPort prayer,
    required ReminderSchedulerPort scheduler,
  }) async {
    calls++;
    seenCity = city;
    seenPrayer = prayer;
    seenScheduler = scheduler;
  }
}

void main() {
  test('start loads the persisted configuration', () async {
    final source = FakePrayerConfigSource();
    final cubit = PrayerConfigCubit(source: source);

    await cubit.start();

    expect(cubit.state, isA<PrayerConfigReady>());
    final ready = cubit.state as PrayerConfigReady;
    expect(ready.config, PrayerConfig.egyptian);
  });

  test('setters persist and emit once per change', () async {
    final source = FakePrayerConfigSource();
    final cubit = PrayerConfigCubit(source: source);
    await cubit.start();

    await cubit.setMethod(PrayerCalculationMethod.ummAlQura);
    await cubit.setMadhab(PrayerMadhab.hanafi);

    final ready = cubit.state as PrayerConfigReady;
    expect(ready.config.method, PrayerCalculationMethod.ummAlQura);
    expect(ready.config.madhab, PrayerMadhab.hanafi);
    expect(source.saves, 2);
  });

  test('selecting the current value does not write again', () async {
    final source = FakePrayerConfigSource();
    final cubit = PrayerConfigCubit(source: source);
    await cubit.start();

    await cubit.setMethod(PrayerCalculationMethod.egyptian);

    expect(source.saves, 0);
  });

  test('a failed save keeps the last confirmed state', () async {
    final source = FakePrayerConfigSource();
    final cubit = PrayerConfigCubit(source: source);
    await cubit.start();
    source.throwOnSave = true;

    await cubit.setMethod(PrayerCalculationMethod.karachi);

    final ready = cubit.state as PrayerConfigReady;
    expect(ready.config.method, PrayerCalculationMethod.egyptian);
  });

  test('a failed load emits failed', () async {
    final source = FakePrayerConfigSource()..throwOnLoad = true;
    final cubit = PrayerConfigCubit(source: source);

    await cubit.start();

    expect(cubit.state, isA<PrayerConfigFailed>());
  });

  test('overlapping method and madhab selections both persist', () async {
    final source = FakePrayerConfigSource();
    final cubit = PrayerConfigCubit(source: source);
    await cubit.start();

    final method = cubit.setMethod(PrayerCalculationMethod.karachi);
    final madhab = cubit.setMadhab(PrayerMadhab.hanafi);
    await Future.wait([method, madhab]);

    expect(source.current.method, PrayerCalculationMethod.karachi);
    expect(source.current.madhab, PrayerMadhab.hanafi);
    expect(source.saves, 2);
  });

  test('per-prayer toggles and pre-adhan minutes persist', () async {
    final source = FakePrayerConfigSource();
    final cubit = PrayerConfigCubit(source: source);
    await cubit.start();

    await cubit.setPrayerEnabled(PrayerName.fajr, false);
    await cubit.setPrayerEnabled(PrayerName.isha, false);
    await cubit.setPreAdhanMinutes(10);

    expect(source.current.enabledPrayers, isNot(contains(PrayerName.fajr)));
    expect(source.current.enabledPrayers, isNot(contains(PrayerName.isha)));
    expect(source.current.enabledPrayers, contains(PrayerName.dhuhr));
    expect(source.current.preAdhanMinutes, 10);
    expect(source.saves, 3);
  });

  test('pre-adhan minutes are clamped to the supported range', () async {
    final source = FakePrayerConfigSource();
    final cubit = PrayerConfigCubit(source: source);
    await cubit.start();

    await cubit.setPreAdhanMinutes(999);
    expect(source.current.preAdhanMinutes, 60);

    await cubit.setPreAdhanMinutes(-5);
    expect(source.current.preAdhanMinutes, 0);
  });

  test('turning the pre-adhan off clears the OS alarm', () async {
    final source = FakePrayerConfigSource();
    final canceller = _FakeCanceller();
    final cubit = PrayerConfigCubit(
      source: source,
      preAdhanCanceller: canceller,
    );
    await cubit.start();

    await cubit.setPreAdhanMinutes(10);
    expect(canceller.calls, 0);

    await cubit.setPreAdhanMinutes(0);
    expect(canceller.calls, 1);
  });

  test(
    'queued mutations survive a close without overwriting each other',
    () async {
      final source = FakePrayerConfigSource();
      final cubit = PrayerConfigCubit(source: source);
      await cubit.start();

      final method = cubit.setMethod(PrayerCalculationMethod.karachi);
      final madhab = cubit.setMadhab(PrayerMadhab.hanafi);
      await cubit.close();
      await Future.wait([method, madhab]);

      expect(source.current.method, PrayerCalculationMethod.karachi);
      expect(source.current.madhab, PrayerMadhab.hanafi);
    },
  );

  test('setters before the first load are dropped', () async {
    final source = FakePrayerConfigSource();
    final cubit = PrayerConfigCubit(source: source);

    await cubit.setMethod(PrayerCalculationMethod.karachi);

    expect(cubit.state, isA<PrayerConfigLoading>());
    expect(source.saves, 0);
  });

  test('a confirmed save replans reminders immediately', () async {
    final source = FakePrayerConfigSource();
    final city = _FakeCity();
    final prayer = _FakePrayer();
    final scheduler = _FakeScheduler();
    final rescheduler = _FakeRescheduler();
    final cubit = PrayerConfigCubit(
      source: source,
      city: city,
      prayer: prayer,
      scheduler: scheduler,
      rescheduler: rescheduler,
    );
    await cubit.start();

    await cubit.setMethod(PrayerCalculationMethod.ummAlQura);

    expect(rescheduler.calls, 1);
    expect(rescheduler.seenCity, same(city));
    expect(rescheduler.seenPrayer, same(prayer));
    expect(rescheduler.seenScheduler, same(scheduler));
    expect(source.saves, 1);
  });

  test('no replan is forced when the seam is not wired', () async {
    final source = FakePrayerConfigSource();
    final cubit = PrayerConfigCubit(source: source);
    await cubit.start();

    await cubit.setMethod(PrayerCalculationMethod.ummAlQura);

    final ready = cubit.state as PrayerConfigReady;
    expect(ready.config.method, PrayerCalculationMethod.ummAlQura);
    expect(source.saves, 1);
  });
}

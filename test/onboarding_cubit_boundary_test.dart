import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/onboarding_status.dart';
import 'package:quran_yahdi/core/domain/prayer_config.dart';
import 'package:quran_yahdi/core/domain/reminders.dart';
import 'package:quran_yahdi/features/onboarding/presentation/onboarding_cubit.dart';
import 'package:quran_yahdi/features/onboarding/presentation/onboarding_state.dart';

// P-021 boundary pinning for the onboarding cubit: the guards at the edges
// of the flow (before start, at the first/last step, same-value writes).

class _City implements CitySource {
  @override
  Future<List<City>> search(String query) async => const [];

  @override
  Future<List<City>> presets() async => const [];

  _City({this.city});

  City? city;

  @override
  Future<City?> selectedCity() async => city;

  @override
  Future<void> select(City value) async => city = value;
}

class _Status implements OnboardingStatusSource {
  bool completed = false;
  int writes = 0;

  @override
  Future<bool> isCompleted() async => completed;

  @override
  Future<void> markCompleted() async {
    writes++;
    completed = true;
  }
}

class _Scheduler implements ReminderSchedulerPort {
  int requests = 0;

  @override
  Future<bool> ensurePermissions() async {
    requests++;
    return true;
  }

  @override
  Future<bool> ensureExactAlarms() async => true;

  @override
  Future<void> scheduleAll(List<ScheduledReminder> reminders) async {}
}

class _Config implements PrayerConfigSource {
  PrayerConfig config = PrayerConfig.egyptian;
  int saves = 0;

  @override
  PrayerConfig get current => config;

  @override
  Stream<PrayerConfig> get changes => const Stream<PrayerConfig>.empty();

  @override
  Future<PrayerConfig> load() async => config;

  @override
  Future<void> save(PrayerConfig value) async {
    saves++;
    config = value;
  }
}

const _cairo = City(
  id: 'cairo',
  nameAr: 'القاهرة',
  nameEn: 'Cairo',
  lat: 30.0444,
  lng: 31.2357,
);

void main() {
  OnboardingCubit make({
    _City? city,
    _Status? status,
    _Scheduler? scheduler,
    _Config? config,
  }) {
    final cubit = OnboardingCubit(
      city: city ?? _City(),
      status: status ?? _Status(),
      reminders: scheduler ?? _Scheduler(),
      prayerConfig: config ?? _Config(),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test('step actions before start are no-ops in the loading state', () async {
    final scheduler = _Scheduler();
    final config = _Config();
    final cubit = make(scheduler: scheduler, config: config);

    cubit.next();
    cubit.back();
    await cubit.setMethod(PrayerCalculationMethod.karachi);
    await cubit.requestReminders();
    await cubit.refreshCity();

    expect(cubit.state, isA<OnboardingLoading>());
    expect(scheduler.requests, 0);
    expect(config.saves, 0);
  });

  test(
    'back on the welcome step and double next stay at the boundary',
    () async {
      final cubit = make();
      await cubit.start();

      cubit.back();
      expect((cubit.state as OnboardingReady).step, OnboardingStep.welcome);

      cubit.next();
      cubit.next();
      expect((cubit.state as OnboardingReady).step, OnboardingStep.setup);

      cubit.back();
      cubit.back();
      expect((cubit.state as OnboardingReady).step, OnboardingStep.welcome);
    },
  );

  test('selecting the already-stored method does not save again', () async {
    final config = _Config();
    final cubit = make(config: config);
    await cubit.start();

    await cubit.setMethod(PrayerCalculationMethod.egyptian);

    expect(config.saves, 0);
    expect(
      (cubit.state as OnboardingReady).method,
      PrayerCalculationMethod.egyptian,
    );
  });

  test('refreshCity clears the card when the city is deselected', () async {
    final city = _City(city: _cairo);
    final cubit = make(city: city);
    await cubit.start();
    expect((cubit.state as OnboardingReady).citySelected, isTrue);

    city.city = null;
    await cubit.refreshCity();

    final state = cubit.state as OnboardingReady;
    expect(state.citySelected, isFalse);
    expect(state.cityName, isNull);
    expect(state.city, isNull);
  });

  test('finishing before start still stores the flag and completes', () async {
    final status = _Status();
    final cubit = make(status: status);

    await cubit.finish();

    expect(status.writes, 1);
    expect((cubit.state as OnboardingReady).completed, isTrue);
  });

  test('a second finish after completion does not write again', () async {
    final status = _Status();
    final cubit = make(status: status);
    await cubit.start();

    await cubit.finish();
    await cubit.finish();

    expect(status.writes, 1);
  });
}

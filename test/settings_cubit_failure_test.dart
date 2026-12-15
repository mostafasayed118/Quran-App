import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/prayer_times.dart';
import 'package:quran_yahdi/core/domain/reminders.dart';
import 'package:quran_yahdi/features/settings/presentation/settings_cubit.dart';
import 'package:quran_yahdi/features/settings/presentation/settings_state.dart';

class _FakeSettings implements ReminderSettingsPort {
  bool azkar = false;
  bool wird = false;
  bool prayer = true;
  Object? azkarWriteError;
  Object? wirdWriteError;
  Object? wirdTimeWriteError;
  Object? rescheduleError;

  @override
  Future<bool> azkarEnabled() async => azkar;

  @override
  Future<String?> azkarTimeHm() async => '06:30';

  @override
  Future<bool> wirdEnabled() async => wird;

  @override
  Future<String?> wirdTimeHm() async => '20:00';

  @override
  Future<void> setAzkarEnabled(bool v) async {
    final e = azkarWriteError;
    if (e != null) throw e;
    azkar = v;
  }

  @override
  Future<void> setAzkarTime(String hm) async {}

  @override
  Future<void> setWirdEnabled(bool v) async {
    final e = wirdWriteError;
    if (e != null) throw e;
    wird = v;
  }

  @override
  Future<void> setWirdTime(String hm) async {
    final e = wirdTimeWriteError;
    if (e != null) throw e;
  }

  @override
  Future<void> reschedule({
    required CitySource city,
    required PrayerTimesPort prayer,
    required ReminderSchedulerPort scheduler,
  }) async {
    final e = rescheduleError;
    if (e != null) throw e;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePrayerSettings implements PrayerReminderSettingsPort {
  Object? writeError;
  bool value = true;

  @override
  Future<bool> prayerEnabled() async => value;

  @override
  Future<void> setPrayerEnabled(bool v) async {
    final e = writeError;
    if (e != null) throw e;
    value = v;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeScheduler implements ReminderSchedulerPort {
  bool granted = true;
  Object? permissionError;
  Object? exactError;

  @override
  Future<bool> ensurePermissions() async {
    final e = permissionError;
    if (e != null) throw e;
    return granted;
  }

  @override
  Future<bool> ensureExactAlarms() async {
    final e = exactError;
    if (e != null) throw e;
    return true;
  }

  @override
  Future<void> scheduleAll(List<ScheduledReminder> reminders) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCity implements CitySource {
  @override
  Future<List<City>> search(String query) async => const [];

  @override
  Future<List<City>> presets() async => const [];

  @override
  Future<City?> selectedCity() async => null;

  @override
  Future<void> select(City city) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePrayer implements PrayerTimesPort {
  @override
  List<PrayerChoice> today(CityCoordinates c, DateTime d) => const [];

  @override
  PrayerChoice nextPrayer(CityCoordinates c, DateTime w) =>
      PrayerChoice(PrayerName.fajr, w);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeSettings settings;
  late _FakePrayerSettings prayerSettings;
  late _FakeScheduler scheduler;

  setUp(() {
    settings = _FakeSettings();
    prayerSettings = _FakePrayerSettings();
    scheduler = _FakeScheduler();
  });

  Future<SettingsCubit> build() async {
    final cubit = SettingsCubit(
      settings: settings,
      prayerSettings: prayerSettings,
      city: _FakeCity(),
      prayer: _FakePrayer(),
      scheduler: scheduler,
    );
    addTearDown(cubit.close);
    await cubit.start();
    expect(cubit.state, isA<SettingsReady>());
    return cubit;
  }

  SettingsReady ready(SettingsCubit c) => c.state as SettingsReady;

  test('a failing prayer write keeps the last confirmed state', () async {
    prayerSettings.writeError = StateError('db locked');
    final cubit = await build();

    await cubit.setPrayerEnabled(false);
    expect(ready(cubit).prayerEnabled, isTrue);
  });

  test('a failing wird write keeps the last confirmed state', () async {
    settings.wirdWriteError = StateError('db locked');
    final cubit = await build();

    await cubit.toggleWird(true);
    expect(ready(cubit).wirdEnabled, isFalse);
  });

  test('a failing wird time write keeps the last confirmed time', () async {
    settings.wirdTimeWriteError = StateError('db locked');
    final cubit = await build();

    await cubit.changeWirdTime('21:15');
    expect(ready(cubit).wirdTimeHm, '20:00');
  });

  test('a permission failure commits the toggle and reports denied', () async {
    scheduler.permissionError = StateError('no plugin');
    final cubit = await build();

    await cubit.setAzkarEnabled(true);
    expect(ready(cubit).azkarEnabled, isTrue);
    expect(ready(cubit).azkarPermissionDenied, isTrue);
  });

  test('an exact-alarm failure never hides the committed toggle', () async {
    scheduler.exactError = StateError('no plugin');
    final cubit = await build();

    await cubit.setAzkarEnabled(true);
    expect(ready(cubit).azkarEnabled, isTrue);
    expect(ready(cubit).azkarPermissionDenied, isFalse);
  });

  test('a reschedule failure is swallowed, state stays ready', () async {
    settings.rescheduleError = StateError('planner gone');
    final cubit = await build();

    await cubit.refreshReminders();
    expect(cubit.state, isA<SettingsReady>());
  });
}

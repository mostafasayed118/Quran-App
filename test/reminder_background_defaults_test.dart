import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:quran_yahdi/app/di/injector.dart';
import 'package:quran_yahdi/app/reminder_background_task.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/prayer_times.dart';
import 'package:quran_yahdi/core/platform/home_widget_updater.dart';

class _ThrowingCity implements CitySource {
  @override
  Future<List<City>> search(String query) async => const [];

  @override
  Future<List<City>> presets() async => const [];

  @override
  Future<City?> selectedCity() async => throw StateError('db locked');

  @override
  Future<void> select(City city) async {}
}

class _Prayer implements PrayerTimesPort {
  @override
  List<PrayerChoice> today(CityCoordinates c, DateTime d) => const [];

  @override
  PrayerChoice nextPrayer(CityCoordinates c, DateTime w) =>
      PrayerChoice(PrayerName.fajr, w);
}

class _Updater implements HomeWidgetUpdater {
  int calls = 0;

  @override
  Future<void> update({
    required String appName,
    required String label,
    required String prayer,
    required String time,
    required String city,
  }) async => calls++;
}

class _TempSupportPathProvider extends PathProviderPlatform {
  _TempSupportPathProvider(this.path);

  final String path;

  @override
  Future<String?> getApplicationSupportPath() async => path;

  @override
  Future<String?> getTemporaryPath() async => path;
}

void main() {
  late Directory tmp;
  late _Updater updater;

  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('quran_yahdi_bg_stamp');
    PathProviderPlatform.instance = _TempSupportPathProvider(tmp.path);
    addTearDown(() {
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    });
  });

  setUp(() async {
    await getIt.reset();
    updater = _Updater();
    getIt
      ..registerSingleton<CitySource>(_ThrowingCity())
      ..registerSingleton<PrayerTimesPort>(_Prayer())
      ..registerSingleton<HomeWidgetUpdater>(updater);
  });

  tearDown(() => getIt.reset());

  test(
    'an unknown background task is answered without running refresh',
    () async {
      var runs = 0;

      expect(
        await handleReminderBackgroundTask(
          'some_other_task',
          refresh: () async => runs++,
        ),
        isTrue,
      );
      expect(runs, 0);
    },
  );

  test('the reminder task runs the refresh body', () async {
    var runs = 0;

    expect(
      await handleReminderBackgroundTask(
        reminderRefreshTask,
        refresh: () async => runs++,
      ),
      isTrue,
    );
    expect(runs, 1);
  });

  test('a failing refresh body reports retry-later, never throws', () async {
    expect(
      await handleReminderBackgroundTask(
        reminderRefreshTask,
        refresh: () async => throw StateError('db locked'),
      ),
      isFalse,
    );
  });

  test(
    'a city read failure leaves the widget untouched, never throws',
    () async {
      await updateHomeWidgetFromState();

      expect(updater.calls, 0);
    },
  );

  test('the stamp lands in the app support directory when available', () async {
    final file = File('${tmp.path}/reminder_refresh_stamp.txt');
    if (file.existsSync()) file.deleteSync();

    await stampReminderRefresh('boot-check');

    expect(file.existsSync(), isTrue);
    expect(await file.readAsString(), contains('boot-check'));
  });
}

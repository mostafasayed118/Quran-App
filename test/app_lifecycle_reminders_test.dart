import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:quran_yahdi/app/app.dart';
import 'package:quran_yahdi/app/bootstrap.dart';
import 'package:quran_yahdi/app/prayer_period_controller.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/di/injector.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/prayer_times.dart' show PrayerTimesPort;
import 'package:quran_yahdi/core/domain/read_cache_trimmer.dart';
import 'package:quran_yahdi/core/domain/reminder_diagnostics.dart';
import 'package:quran_yahdi/core/domain/reminders.dart';
import 'package:quran_yahdi/features/home/presentation/home_cubit.dart';
import 'package:quran_yahdi/features/home/presentation/home_screen.dart';

class _TempSupportPathProvider extends PathProviderPlatform {
  _TempSupportPathProvider(this.path);

  final String path;

  @override
  Future<String?> getApplicationSupportPath() async => path;
}

const _cairo = City(
  id: 'cairo',
  nameAr: 'القاهرة',
  nameEn: 'Cairo',
  lat: 30.0444,
  lng: 31.2357,
);

class _FakeDiagnostics implements ReminderDiagnostics {
  bool allowed = false;
  bool failAllowedRead = false;
  int openCalls = 0;

  @override
  Future<bool> exactAlarmsAllowed() async {
    if (failAllowedRead) throw StateError('probe unavailable');
    return allowed;
  }

  @override
  Future<bool> notificationsEnabled() async => true;

  @override
  Future<bool?> batteryOptimizationIgnored() async => null;

  @override
  Future<bool> openBatteryOptimizationSettings() async => false;

  @override
  Future<bool> openExactAlarmSettings() async {
    openCalls++;
    return true;
  }
}

class _FakeSettingsPort implements ReminderSettingsPort {
  bool azkar = true;
  bool wird = false;
  bool failAzkarRead = false;

  @override
  Future<bool> azkarEnabled() async {
    if (failAzkarRead) throw StateError('settings read failed');
    return azkar;
  }

  @override
  Future<String?> azkarTimeHm() async => null;

  @override
  Future<bool> wirdEnabled() async => wird;

  @override
  Future<String?> wirdTimeHm() async => null;

  @override
  Future<void> setAzkarEnabled(bool enabled) async => azkar = enabled;

  @override
  Future<void> setAzkarTime(String hm) async {}

  @override
  Future<void> setWirdEnabled(bool enabled) async => wird = enabled;

  @override
  Future<void> setWirdTime(String hm) async {}

  @override
  Future<void> reschedule({
    required CitySource city,
    required PrayerTimesPort prayer,
    required ReminderSchedulerPort scheduler,
  }) async {}
}

class _FakePrayerPort implements PrayerReminderSettingsPort {
  bool enabled = false;

  @override
  Future<bool> prayerEnabled() async => enabled;

  @override
  Future<void> setPrayerEnabled(bool enabled) async => this.enabled = enabled;
}

class _CountingRescheduler implements ReminderRescheduler {
  int calls = 0;

  @override
  Future<void> reschedule({
    required CitySource city,
    required PrayerTimesPort prayer,
    required ReminderSchedulerPort scheduler,
  }) async {
    calls++;
  }
}

class _CountingTrimmer implements ReadCacheTrimmer {
  int trims = 0;

  @override
  void trimReadCache() => trims++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeDiagnostics diagnostics;
  late _FakeSettingsPort settings;
  late _FakePrayerPort prayerPort;
  late _CountingRescheduler rescheduler;
  late _CountingTrimmer trimmer;

  setUpAll(() {
    final tmp = Directory.systemTemp.createTempSync('quran_yahdi_lifecycle');
    PathProviderPlatform.instance = _TempSupportPathProvider(tmp.path);
    addTearDown(() {
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    });
  });

  setUp(() async {
    await configureDependencies(
      audioRootResolver: defaultAudioRootResolver,
      citiesLoader: () async => const <Map<String, dynamic>>[],
    );
    await getIt<CitySource>().select(_cairo);

    diagnostics = _FakeDiagnostics();
    settings = _FakeSettingsPort();
    prayerPort = _FakePrayerPort();
    rescheduler = _CountingRescheduler();
    trimmer = _CountingTrimmer();

    Future<void> swap<T extends Object>(T instance) async {
      if (getIt.isRegistered<T>()) await getIt.unregister<T>();
      getIt.registerSingleton<T>(instance);
    }

    await swap<ReminderDiagnostics>(diagnostics);
    await swap<ReminderSettingsPort>(settings);
    await swap<PrayerReminderSettingsPort>(prayerPort);
    await swap<ReminderRescheduler>(rescheduler);
    await swap<ReadCacheTrimmer>(trimmer);
  });

  tearDown(() async {
    await getIt<AppDatabase>().close();
    await getIt.reset();
    resetDependenciesForTest();
  });

  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
  }

  Future<void> boot(WidgetTester tester) async {
    await tester.pumpWidget(const QuranYahdiApp());
    await flush(tester);
  }

  void lifecycle(AppLifecycleState state) {
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(state);
  }

  /// Unmounts inside the test body so drift stream-close timers fire
  /// before the binding verifies that no timer is pending at disposal.
  Future<void> unmount(WidgetTester tester) async {
    // The period controller is a getIt singleton: unmounting the tree does
    // not stop its boundary timer, which the binding would report pending.
    if (getIt.isRegistered<PrayerPeriodController>()) {
      getIt<PrayerPeriodController>().stop();
    }
    // Let the splash hold and fade finish on the fake clock so no ticker
    // or hold timer outlives the tree.
    await tester.pump(const Duration(seconds: 2));
    // The home route cubit owns a long prayer-refresh timer that only its
    // close() cancels, and the scope close races the pending-timer check.
    // Close it explicitly while the tree is still mounted.
    final home = find.byType(HomeScreen);
    if (home.evaluate().isNotEmpty) {
      final cubit = tester.element(home).read<HomeCubit>();
      await tester.runAsync(() => cubit.close());
    }
    await tester.pumpWidget(const SizedBox.shrink());
    // Route cubits close asynchronously on dispose (the home cubit's
    // prayer-refresh timer is cancelled only after its config subscription
    // cancel lands), so give the real event loop several turns to finish.
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('pausing trims the read cache; other states do nothing', (
    tester,
  ) async {
    await boot(tester);
    final before = rescheduler.calls;

    lifecycle(AppLifecycleState.inactive);
    lifecycle(AppLifecycleState.hidden);
    lifecycle(AppLifecycleState.detached);
    await flush(tester);
    expect(trimmer.trims, 0);
    expect(rescheduler.calls, before);

    lifecycle(AppLifecycleState.paused);
    await flush(tester);
    expect(trimmer.trims, 1);
    await unmount(tester);
  });

  testWidgets('resume without a grant change re-plans once', (tester) async {
    await boot(tester);
    final before = rescheduler.calls;

    lifecycle(AppLifecycleState.resumed);
    await flush(tester);

    expect(rescheduler.calls, before + 1);
    await unmount(tester);
  });

  testWidgets('resume after the exact-alarm grant lands re-plans twice', (
    tester,
  ) async {
    await boot(tester);
    diagnostics.allowed = true;
    final before = rescheduler.calls;

    lifecycle(AppLifecycleState.resumed);
    await flush(tester);

    // Once for the stale-plan refresh, once for the grant change itself.
    expect(rescheduler.calls, before + 2);
    expect(find.text('المنبه الدقيق يخلّي التذكيرات تصلوا'), findsNothing);
    await unmount(tester);
  });

  testWidgets('resume prompts for exact alarms and dismissal sticks', (
    tester,
  ) async {
    await boot(tester);

    lifecycle(AppLifecycleState.resumed);
    await flush(tester);

    expect(find.text('المنبه الدقيق يخلّي التذكيرات تصلوا'), findsOneWidget);
    await tester.tap(find.text('إلغاء لهذه الجلسة'));
    await flush(tester);
    expect(find.text('المنبه الدقيق يخلّي التذكيرات تصلوا'), findsNothing);

    lifecycle(AppLifecycleState.resumed);
    await flush(tester);
    expect(find.text('المنبه الدقيق يخلّي التذكيرات تصلوا'), findsNothing);
    await unmount(tester);
  });

  testWidgets('the prompt action opens the system exact-alarm screen', (
    tester,
  ) async {
    await boot(tester);

    lifecycle(AppLifecycleState.resumed);
    await flush(tester);
    await tester.tap(find.text('فتح إعدادات المنبه الدقيق'));
    await flush(tester);

    expect(diagnostics.openCalls, 1);
    expect(find.text('المنبه الدقيق يخلّي التذكيرات تصلوا'), findsNothing);
    await unmount(tester);
  });

  testWidgets('no prompt when every reminder family is off', (tester) async {
    settings.azkar = false;
    await boot(tester);

    lifecycle(AppLifecycleState.resumed);
    await flush(tester);

    expect(find.text('المنبه الدقيق يخلّي التذكيرات تصلوا'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a failing grant probe shows no prompt and does not crash', (
    tester,
  ) async {
    diagnostics.failAllowedRead = true;
    await boot(tester);

    lifecycle(AppLifecycleState.resumed);
    await flush(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('المنبه الدقيق يخلّي التذكيرات تصلوا'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a failing settings read suppresses the prompt', (tester) async {
    settings.failAzkarRead = true;
    await boot(tester);

    lifecycle(AppLifecycleState.resumed);
    await flush(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('المنبه الدقيق يخلّي التذكيرات تصلوا'), findsNothing);
    await unmount(tester);
  });
}

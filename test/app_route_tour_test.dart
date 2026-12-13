import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:quran_yahdi/app/bootstrap.dart';
import 'package:quran_yahdi/app/onboarding_gate.dart';
import 'package:quran_yahdi/app/router.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/di/injector.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/onboarding_status.dart';
import 'package:quran_yahdi/core/domain/reminder_diagnostics.dart';
import 'package:quran_yahdi/core/theme/app_theme.dart';
import 'package:quran_yahdi/core/utils/app_routes.dart';
import 'package:quran_yahdi/core/widgets/placeholder_screen.dart';
import 'package:quran_yahdi/features/asma/presentation/asma_screen.dart';
import 'package:quran_yahdi/features/azkar/presentation/azkar_screen.dart';
import 'package:quran_yahdi/features/duas/presentation/duas_screen.dart';
import 'package:quran_yahdi/features/feelings/presentation/feeling_verses_screen.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_screen.dart';
import 'package:quran_yahdi/features/feelings/presentation/saved_verses_screen.dart';
import 'package:quran_yahdi/features/feelings/presentation/verse_detail_screen.dart';
import 'package:quran_yahdi/features/hijri/presentation/hijri_screen.dart';
import 'package:quran_yahdi/features/home/presentation/home_screen.dart';
import 'package:quran_yahdi/features/library/presentation/hadith/hadith_screen.dart';
import 'package:quran_yahdi/features/library/presentation/library_screen.dart';
import 'package:quran_yahdi/features/library/presentation/search/translation_search_screen.dart';
import 'package:quran_yahdi/features/onboarding/presentation/onboarding_screen.dart';
import 'package:quran_yahdi/features/prayer/presentation/city_picker/city_picker_screen.dart';
import 'package:quran_yahdi/features/prayer/presentation/countdown/next_prayer_countdown_screen.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_config/prayer_config_screen.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_month/prayer_month_screen.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_screen.dart';
import 'package:quran_yahdi/features/qibla/presentation/qibla_screen.dart';
import 'package:quran_yahdi/features/quran/presentation/bookmarks/bookmarks_screen.dart';
import 'package:quran_yahdi/features/quran/presentation/bookmarks/folder_bookmarks_screen.dart';
import 'package:quran_yahdi/features/quran/presentation/index/juz_index_screen.dart';
import 'package:quran_yahdi/features/quran/presentation/reader/reader_screen.dart';
import 'package:quran_yahdi/features/quran/presentation/search/quran_search_screen.dart';
import 'package:quran_yahdi/features/quran/presentation/workspace/quran_tab_screen.dart';
import 'package:quran_yahdi/features/ramadan/presentation/qada_screen.dart';
import 'package:quran_yahdi/features/ramadan/presentation/ramadan_screen.dart';
import 'package:quran_yahdi/features/recitation/presentation/downloads/downloads_screen.dart';
import 'package:quran_yahdi/features/recitation/presentation/packs/reciter_packs_screen.dart';
import 'package:quran_yahdi/features/recitation/presentation/reciter_surahs/reciter_surahs_screen.dart';
import 'package:quran_yahdi/features/recitation/presentation/reciters/reciters_screen.dart';
import 'package:quran_yahdi/features/settings/presentation/adhan_picker_screen.dart';
import 'package:quran_yahdi/features/settings/presentation/principles_screen.dart';
import 'package:quran_yahdi/features/settings/presentation/settings_screen.dart';
import 'package:quran_yahdi/features/tasbih/presentation/tasbih_screen.dart';
import 'package:quran_yahdi/features/tracker/presentation/tracker_screen.dart';
import 'package:quran_yahdi/features/update/presentation/update_gate_screen.dart';
import 'package:quran_yahdi/features/zakat/presentation/zakat_screen.dart';

import 'support/host.dart';

/// The invalid-params copy the feelings routes render for bad parameters.
const String _invalidParams = 'البيانات المطلوبة غير صحيحة.';

class _TempSupportPathProvider extends PathProviderPlatform {
  _TempSupportPathProvider(this.path);

  final String path;

  @override
  Future<String?> getApplicationSupportPath() async => path;
}

/// Settings reads the OS reminder diagnostics on build; the real channel
/// implementation has no platform side in tests, so the tour swaps in this
/// quiet port (its dedicated tests live with the notifications feature).
class _QuietDiagnostics implements ReminderDiagnostics {
  const _QuietDiagnostics();

  @override
  Future<bool> notificationsEnabled() async => true;

  @override
  Future<bool> exactAlarmsAllowed() async => true;

  @override
  Future<bool?> batteryOptimizationIgnored() async => null;

  @override
  Future<bool> openBatteryOptimizationSettings() async => false;

  @override
  Future<bool> openExactAlarmSettings() async => false;
}

const _cairo = City(
  id: 'cairo',
  nameAr: 'القاهرة',
  nameEn: 'Cairo',
  lat: 30.0444,
  lng: 31.2357,
);

/// Bounded frame pumping (never pumpAndSettle: drift loads in the background).
/// Each round also gives the real event loop a turn so the file-backed
/// database (background isolate) can answer queries and async route
/// redirects can settle; the fake-async clock alone starves both.
Future<void> _pumpRounds(WidgetTester tester, {int rounds = 4}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
  }
}

/// Unmounts the tree inside the test body and flushes the clocks: closing
/// the route cubits shuts their drift watch streams, which schedules a
/// zero-length timer that must fire before the binding verifies that no
/// timer is pending after disposal.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 100));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 5)),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

/// Pumps until [finder] matches or [maxRounds] is reached.
Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  int maxRounds = 80,
}) async {
  for (var i = 0; i < maxRounds && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    final tmp = Directory.systemTemp.createTempSync('quran_yahdi_route_tour');
    PathProviderPlatform.instance = _TempSupportPathProvider(tmp.path);
    // The qibla route subscribes to the real magnetometer stream; a silent
    // sensor (listen/cancel accepted, no samples) is the no-sensor device.
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/sensors/method'),
      (call) async => null,
    );
    messenger.setMockStreamHandler(
      const EventChannel('dev.fluttercommunity.plus/sensors/magnetometer'),
      MockStreamHandler.inline(
        onListen: (arguments, events) {},
        onCancel: (arguments) async {},
      ),
    );
    addTearDown(() {
      messenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/sensors/method'),
        null,
      );
      messenger.setMockStreamHandler(
        const EventChannel('dev.fluttercommunity.plus/sensors/magnetometer'),
        null,
      );
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    });
  });

  setUp(() async {
    // Full boot with every real bundled loader and a writable root, so no
    // route takes its degraded redirect: each builder and its lazy DI
    // registrations must really resolve.
    await configureDependencies(
      audioRootResolver: defaultAudioRootResolver,
      citiesLoader: defaultCitiesLoader,
      azkarLoader: defaultAzkarLoader,
      duasLoader: defaultDuasLoader,
      ruqyahLoader: defaultRuqyahLoader,
      asmaLoader: defaultAsmaLoader,
      libraryCatalogLoader: defaultLibraryCatalogLoader,
      libraryRootResolver: defaultLibraryRootResolver,
    );
    if (getIt.isRegistered<ReminderDiagnostics>()) {
      await getIt.unregister<ReminderDiagnostics>();
    }
    getIt.registerSingleton<ReminderDiagnostics>(const _QuietDiagnostics());
    await getIt<CitySource>().select(_cairo);
    // The tour drives an onboarded install: with a fresh database the
    // onboarding gate's first read lands false mid-tour and redirects every
    // later route back to the flow. Marking completed (and settling the
    // gate cache) keeps each visit on its requested route; the onboarding
    // routes themselves get a dedicated test below with a reset gate.
    await getIt<OnboardingStatusSource>().markCompleted();
    await getIt<OnboardingGate>().reload();
  });

  tearDown(() async {
    await getIt<AppDatabase>().close();
    await getIt.reset();
    resetDependenciesForTest();
  });

  Future<void> pumpHome(WidgetTester tester) async {
    // Warm the file-backed database (asset copy + open) once, off the frame
    // clock, so navigations are not gated by first-open I/O.
    await tester.runAsync(
      () => getIt<AppDatabase>().customSelect('SELECT 1').getSingle(),
    );
    AppRouter.router.go(AppRoutes.home);
    await tester.pumpWidget(
      routedAppShell(router: AppRouter.router, darkTheme: AppTheme.dark),
    );
    await _pumpUntil(tester, find.byType(HomeScreen));
    await _pumpRounds(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  Future<void> visit(
    WidgetTester tester,
    String path,
    Finder finder, {
    int maxRounds = 80,
  }) async {
    AppRouter.router.go(path);
    await _pumpUntil(tester, finder, maxRounds: maxRounds);
    await _pumpRounds(tester, rounds: 3);
    expect(finder, findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  testWidgets('shell routes render their screens', (tester) async {
    await pumpHome(tester);

    await visit(tester, AppRoutes.quran, find.byType(QuranTabScreen));
    await visit(tester, AppRoutes.juzIndex, find.byType(JuzIndexScreen));
    // No route extra: the builder's recoverFocus closure runs against the
    // selected city (Cairo, chosen in setUp) instead of an uncaught throw.
    await visit(
      tester,
      AppRoutes.nextPrayerCountdown,
      find.byType(NextPrayerCountdownScreen),
    );
    await _pumpRounds(tester, rounds: 8);
    expect(tester.takeException(), isNull);
    await visit(tester, AppRoutes.prayerTimes, find.byType(PrayerTimesScreen));
    await visit(tester, AppRoutes.azkar, find.byType(AzkarScreen));
    await visit(tester, '/no-such-route', find.byType(PlaceholderScreen));
    await _unmount(tester);
  });

  testWidgets('reading routes render their screens', (tester) async {
    await pumpHome(tester);

    await visit(
      tester,
      quranSearchPath(query: 'كتاب'),
      find.byType(QuranSearchScreen),
    );
    await visit(tester, AppRoutes.bookmarks, find.byType(BookmarksScreen));
    await visit(
      tester,
      bookmarksFolderPath('تفسير'),
      find.byType(FolderBookmarksScreen),
    );
    await visit(
      tester,
      quranReaderPath(surah: 1, ayah: 1),
      find.byType(ReaderScreen),
      maxRounds: 160,
    );
    await visit(tester, AppRoutes.update, find.byType(UpdateGateScreen));
    await _unmount(tester);
  });

  testWidgets('library routes render their screens', (tester) async {
    await pumpHome(tester);

    final packId = await tester.runAsync(() async {
      final packs = await defaultLibraryCatalogLoader();
      return packs.isEmpty ? null : packs.first['id'] as String?;
    });
    expect(packId, isNotNull, reason: 'the bundled catalog declares packs');

    await visit(tester, AppRoutes.library, find.byType(LibraryScreen));
    await visit(tester, hadithBrowsePath(packId!), find.byType(HadithScreen));
    await visit(
      tester,
      AppRoutes.librarySearch,
      find.byType(TranslationSearchScreen),
    );
    await _unmount(tester);
  });

  testWidgets('prayer and worship routes render their screens', (tester) async {
    await pumpHome(tester);

    await visit(tester, AppRoutes.cityPicker, find.byType(CityPickerScreen));
    await visit(
      tester,
      AppRoutes.prayerSettings,
      find.byType(PrayerConfigScreen),
    );
    await visit(tester, AppRoutes.prayerMonth, find.byType(PrayerMonthScreen));
    await visit(tester, AppRoutes.tasbih, find.byType(TasbihScreen));
    await visit(tester, AppRoutes.duas, find.byType(DuasScreen));
    await visit(tester, AppRoutes.worship, find.byType(TrackerScreen));
    await visit(tester, AppRoutes.ramadan, find.byType(RamadanScreen));
    await visit(tester, AppRoutes.qada, find.byType(QadaScreen));
    await visit(tester, AppRoutes.zakat, find.byType(ZakatScreen));
    await visit(tester, AppRoutes.hijri, find.byType(HijriScreen));
    await visit(tester, AppRoutes.asma, find.byType(AsmaScreen));
    await _unmount(tester);
  });

  testWidgets('qibla route renders without a sensor', (tester) async {
    await pumpHome(tester);

    await visit(tester, AppRoutes.qibla, find.byType(QiblaScreen));
    await _unmount(tester);
  });

  testWidgets('onboarding routes render on a reset gate', (tester) async {
    // A completed gate redirects the flow routes home by design; resetting
    // the cache (no source attached) leaves decide() passive, which is the
    // state a first-run install is in until its first read lands.
    AppRouter.onboardingGate.reset();
    await pumpHome(tester);

    await visit(tester, AppRoutes.onboarding, find.byType(OnboardingScreen));
    await visit(
      tester,
      AppRoutes.onboardingCity,
      find.byType(CityPickerScreen),
    );
    await _unmount(tester);
  });

  testWidgets('settings and feelings routes render their screens', (
    tester,
  ) async {
    await pumpHome(tester);

    await visit(tester, AppRoutes.settings, find.byType(SettingsScreen));
    await visit(tester, AppRoutes.adhanPicker, find.byType(AdhanPickerScreen));
    await visit(tester, AppRoutes.principles, find.byType(PrinciplesScreen));
    await visit(tester, AppRoutes.feelings, find.byType(FeelingsScreen));
    await visit(
      tester,
      feelingsVersesPath('amal'),
      find.byType(FeelingVersesScreen),
    );
    // Missing feeling key: the builder's invalid-params scaffold, not a crash.
    AppRouter.router.go(AppRoutes.feelingsVerses);
    await _pumpUntil(tester, find.text(_invalidParams));
    await _pumpRounds(tester);
    expect(find.text(_invalidParams), findsWidgets);
    expect(tester.takeException(), isNull);

    // 39:53 is the first catalog verse of the amal feeling; the detail
    // cubit refuses surah/ayah pairs outside its feeling's verse list.
    await visit(
      tester,
      feelingsVersePath(39, 53, 'amal'),
      find.byType(VerseDetailScreen),
      maxRounds: 160,
    );
    // Out-of-range ayah: the redirect lands on the invalid-params verse path.
    AppRouter.router.go(feelingsVersePath(1, 9999, 'amal'));
    await _pumpUntil(tester, find.text(_invalidParams));
    await _pumpRounds(tester);
    expect(find.text(_invalidParams), findsWidgets);
    expect(find.byType(VerseDetailScreen), findsNothing);
    expect(tester.takeException(), isNull);

    await visit(
      tester,
      AppRoutes.feelingsSaved,
      find.byType(SavedVersesScreen),
    );
    await _unmount(tester);
  });

  testWidgets('recitation routes render their screens', (tester) async {
    await pumpHome(tester);

    await visit(tester, AppRoutes.recitation, find.byType(RecitersScreen));
    await visit(
      tester,
      AppRoutes.reciterPacks,
      find.byType(ReciterPacksScreen),
    );
    await visit(
      tester,
      reciterSurahsPath('1-1'),
      find.byType(ReciterSurahsScreen),
    );
    await visit(tester, AppRoutes.downloads, find.byType(DownloadsScreen));
    await _unmount(tester);
  });
}

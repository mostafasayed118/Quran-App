import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/daily_ayah.dart';
import 'package:quran_yahdi/core/domain/ramadan_calendar.dart';
import 'package:quran_yahdi/core/utils/app_routes.dart';
import 'package:quran_yahdi/features/home/presentation/home_cubit.dart';
import 'package:quran_yahdi/features/home/presentation/home_screen.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/last_read_repository.dart';

import 'support/fake_prayer_time_service.dart';
import 'support/host.dart';
import 'support/test_db.dart';

class _NoCity implements CitySource {
  @override
  Future<List<City>> search(String query) async => const [];

  @override
  Future<List<City>> presets() async => const [];

  @override
  Future<City?> selectedCity() async => null;

  @override
  Future<void> select(City value) async {}
}

class _Calendar implements RamadanCalendar {
  @override
  ({int year, int month, int day}) hijriDate(DateTime date) =>
      (year: 1448, month: 6, day: 16);

  @override
  DateTime gregorianDate(int year, int month, int day) => DateTime(2026, 11, 5);

  @override
  int daysInMonth(int year, int month) => 29;

  @override
  String monthName(int year, int month) => 'جمادى الآخرة';
}

class _FixedDailyAyah implements DailyAyahSource {
  _FixedDailyAyah(this.ayah);

  final DailyAyah? ayah;

  @override
  Future<DailyAyah?> forDate(DateTime day) async => ayah;
}

const _approvedAyah = DailyAyah(
  surah: 2,
  ayah: 45,
  surahNameAr: 'البقرة',
  surahNameEn: 'Al-Baqarah',
  text: 'وَٱسْتَعِينُوا۟ بِٱلصَّبْرِ وَٱلصَّلَوٰةِ',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  late List<MethodCall> calls;
  var failPlatform = false;

  setUp(() {
    calls = <MethodCall>[];
    failPlatform = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (failPlatform) {
            throw PlatformException(code: 'unavailable', message: 'no sheet');
          }
          return 'success';
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
  }) async {
    final db = newTestDb();
    final cubit = HomeCubit(
      lastRead: LastReadRepository(db),
      ayahs: AyahRepository(db),
      prayer: FakePrayerTimeService(),
      city: _NoCity(),
      hijriCalendar: () async => _Calendar(),
      dailyAyah: _FixedDailyAyah(_approvedAyah),
    );
    addTearDown(cubit.close);
    await cubit.start();
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => BlocProvider<HomeCubit>.value(
            value: cubit,
            child: const HomeScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.azkar,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('stub-azkar'))),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(routedAppShell(router: router, locale: locale));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
  }

  testWidgets('the share action sends the ayah text with its link', (
    tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.byKey(const Key('home-daily-ayah-share')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(calls, hasLength(1));
    final args = calls.single.arguments as Map<dynamic, dynamic>;
    final text = args['text'] as String;
    expect(text, contains(_approvedAyah.text));
  });

  testWidgets('a refused share sheet is swallowed by the card', (tester) async {
    failPlatform = true;
    await pumpHome(tester);

    await tester.tap(find.byKey(const Key('home-daily-ayah-share')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('home-daily-ayah')), findsOneWidget);
  });

  testWidgets('in English the card names the surah in English', (tester) async {
    await pumpHome(tester, locale: const Locale('en'));

    expect(find.textContaining('Al-Baqarah'), findsWidgets);
  });

  testWidgets('a quick link tile opens its route', (tester) async {
    await pumpHome(tester);

    await tester.dragUntilVisible(
      find.text('الأذكار اليومية'),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    await tester.pump();
    await tester.tap(find.text('الأذكار اليومية'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('stub-azkar'), findsOneWidget);
  });
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/ramadan_calendar.dart';
import 'package:quran_yahdi/core/utils/city_clock.dart';
import 'package:quran_yahdi/features/hijri/data/hijri_service.dart';
import 'package:quran_yahdi/features/home/presentation/home_cubit.dart';
import 'package:quran_yahdi/features/home/presentation/home_screen.dart';
import 'package:quran_yahdi/features/home/presentation/home_state.dart';
import 'package:quran_yahdi/features/prayer/data/city_repository.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/last_read_repository.dart';

import 'support/fake_prayer_time_service.dart';
import 'support/fakes.dart';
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

void main() {
  late AppDatabase db;
  late LastReadRepository lastRead;
  late AyahRepository ayahs;
  late CityRepository city;

  setUp(() async {
    db = newTestDb();
    lastRead = LastReadRepository(db);
    ayahs = AyahRepository(db);
    city = CityRepository(db: db, loader: () async => [cairoCity.toJson()]);
    await city.select(cairoCity);
  });

  Future<HomeCubit> pumpHome(WidgetTester tester) async {
    final cubit = HomeCubit(
      lastRead: lastRead,
      ayahs: ayahs,
      prayer: FakePrayerTimeService(),
      city: city,
      hijriCalendar: () async => _Calendar(),
    );
    addTearDown(cubit.close);
    await cubit.start();
    await pumpAppHost(
      tester,
      wrap: (app) => BlocProvider<HomeCubit>.value(value: cubit, child: app),
      home: const HomeScreen(),
    );
    return cubit;
  }

  testWidgets('the greeting carries the Hijri date and the city', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.text('السلام عليكم ورحمة الله'), findsOneWidget);
    expect(find.text('اليوم المبارك'), findsOneWidget);
    expect(
      find.text('تقبّل الله طاعتكم، وبورك في يومكم وسعيكم'),
      findsOneWidget,
    );
    expect(find.text('١٦ جمادى الآخرة ١٤٤٨ هـ • القاهرة'), findsOneWidget);
  });

  testWidgets('the strip shows the schedule without shadowing the hero', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.byKey(const Key('home-prayer-strip')), findsOneWidget);
    // The hero's prayer name is still a single match: the strip cells are
    // RichText and do not register as plain `Text` finds.
    expect(find.text('فجر'), findsOneWidget);
    expect(find.text('٠٤:٤٥'), findsOneWidget);
  });

  testWidgets('the quick access exposes the four curated destinations', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.text('الوصول السريع'), findsOneWidget);
    expect(find.text('فهرس السور'), findsOneWidget);
    expect(find.text('الأذكار اليومية'), findsOneWidget);
    expect(find.text('اتجاه القبلة'), findsOneWidget);
    expect(find.text('ختمات القرآن'), findsOneWidget);
    expect(find.text('١١٤ سورة كريمة'), findsOneWidget);
  });

  testWidgets(
    'without a city the greeting keeps the date and hides the strip',
    (tester) async {
      final cubit = HomeCubit(
        lastRead: lastRead,
        ayahs: ayahs,
        prayer: FakePrayerTimeService(),
        city: _NoCity(),
        hijriCalendar: () async => _Calendar(),
      );
      addTearDown(cubit.close);
      await cubit.start();
      await pumpAppHost(
        tester,
        wrap: (app) => BlocProvider<HomeCubit>.value(value: cubit, child: app),
        home: const HomeScreen(),
      );

      expect(find.text('١٦ جمادى الآخرة ١٤٤٨ هـ'), findsOneWidget);
      expect(find.byKey(const Key('home-prayer-strip')), findsNothing);
      expect(find.text('اختر مدينتك'), findsOneWidget);
    },
  );

  test('the saved Hijri correction is applied exactly once', () async {
    final cubit = HomeCubit(
      lastRead: lastRead,
      ayahs: ayahs,
      prayer: FakePrayerTimeService(),
      city: city,
      hijriCalendar: () async => HijriService(offsetDays: 1),
    );
    addTearDown(cubit.close);
    await cubit.start();

    final expected = HijriService(offsetDays: 1)
        .hijriDate(cityWallClock(DateTime.now(), cairoCity.timezone));
    expect((cubit.state as HomeReady).hijri!.day, expected.day);
  });

  testWidgets('a failed Hijri build hides the date, not the dashboard', (
    tester,
  ) async {
    final cubit = HomeCubit(
      lastRead: lastRead,
      ayahs: ayahs,
      prayer: FakePrayerTimeService(),
      city: city,
      hijriCalendar: () async => throw StateError('hijri down'),
    );
    addTearDown(cubit.close);
    await cubit.start();
    await pumpAppHost(
      tester,
      wrap: (app) => BlocProvider<HomeCubit>.value(value: cubit, child: app),
      home: const HomeScreen(),
    );

    expect(find.text('السلام عليكم ورحمة الله'), findsOneWidget);
    expect(find.textContaining('هـ'), findsNothing);
  });
}

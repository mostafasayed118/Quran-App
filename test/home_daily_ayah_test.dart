import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/daily_ayah.dart';
import 'package:quran_yahdi/core/domain/ramadan_calendar.dart';
import 'package:quran_yahdi/features/home/presentation/home_cubit.dart';
import 'package:quran_yahdi/features/home/presentation/home_screen.dart';
import 'package:quran_yahdi/features/library/data/pack_downloader.dart';
import 'package:quran_yahdi/features/library/presentation/ayah_sheet/pack_downloader_scope.dart';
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
  late AppDatabase db;
  late LastReadRepository lastRead;
  late AyahRepository ayahs;

  setUp(() {
    db = newTestDb();
    lastRead = LastReadRepository(db);
    ayahs = AyahRepository(db);
  });

  Future<HomeCubit> pumpHome(
    WidgetTester tester, {
    DailyAyahSource? dailyAyah,
    double? textScale,
    PackDownloader? packDownloader,
  }) async {
    final cubit = HomeCubit(
      lastRead: lastRead,
      ayahs: ayahs,
      prayer: FakePrayerTimeService(),
      city: _NoCity(),
      hijriCalendar: () async => _Calendar(),
      dailyAyah: dailyAyah,
    );
    addTearDown(cubit.close);
    await cubit.start();
    await pumpAppHost(
      tester,
      wrap: (app) => BlocProvider<HomeCubit>.value(value: cubit, child: app),
      home: packDownloader == null
          ? const HomeScreen()
          : PackDownloaderScope(
              downloader: packDownloader,
              child: const HomeScreen(),
            ),
      textScale: textScale,
    );
    return cubit;
  }

  testWidgets('the card shows the exact ayah text and its reference', (
    tester,
  ) async {
    await pumpHome(tester, dailyAyah: _FixedDailyAyah(_approvedAyah));

    expect(find.byKey(const Key('home-daily-ayah')), findsOneWidget);
    expect(find.textContaining('وَٱسْتَعِينُوا۟'), findsOneWidget);
    expect(find.text('سورة البقرة • الآية ٤٥'), findsOneWidget);
    expect(find.text('قراءة التفسير'), findsOneWidget);
    expect(find.byKey(const Key('home-daily-ayah-share')), findsOneWidget);
  });

  testWidgets('the card survives a 2.0 text scale', (tester) async {
    await pumpHome(
      tester,
      dailyAyah: _FixedDailyAyah(_approvedAyah),
      textScale: 2,
    );

    expect(find.byKey(const Key('home-daily-ayah')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without an approved list the card is absent', (tester) async {
    await pumpHome(tester);

    expect(find.byKey(const Key('home-daily-ayah')), findsNothing);
    expect(find.text('قراءة التفسير'), findsNothing);
  });

  testWidgets('the CTA opens the installed-tafsir sheet', (tester) async {
    final tempRoot = Directory.systemTemp.createTempSync('qy_home_ayah');
    addTearDown(() => tempRoot.deleteSync(recursive: true));
    // P-017 test migration (setup only, assertion unchanged): the sheet
    // reads its downloader from the composition-root scope.
    final scopedDownloader = PackDownloader(
      db,
      libraryRootResolver: () async => tempRoot,
    );

    await pumpHome(
      tester,
      dailyAyah: _FixedDailyAyah(_approvedAyah),
      packDownloader: scopedDownloader,
    );
    await tester.tap(find.byKey(const Key('home-daily-ayah-cta')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('تفسير الآية وترجمتها'), findsOneWidget);
  });
}

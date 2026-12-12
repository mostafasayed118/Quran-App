import 'package:drift/drift.dart' show Value;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/home/presentation/home_cubit.dart';
import 'package:quran_yahdi/features/home/presentation/home_screen.dart';
import 'package:quran_yahdi/features/prayer/data/city_repository.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/last_read_repository.dart';

import 'support/fakes.dart' show cairoCity;
import 'support/host.dart';
import 'support/prayer_fixtures.dart' show FakePrayerTimeService;
import 'support/test_db.dart';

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
    await db
        .into(db.surahs)
        .insert(
          SurahsCompanion.insert(
            id: const Value(2),
            nameAr: 'البقرة',
            nameEn: 'Al-Baqarah',
            revelationType: 'Medinan',
            ayahCount: 286,
            pagesStart: 2,
            pagesEnd: 49,
          ),
        );
    await db
        .into(db.ayahs)
        .insert(
          AyahsCompanion.insert(
            id: const Value(8),
            surahId: 2,
            numberInSurah: 5,
            juz: 1,
            page: 2,
            textUthmani: 'ذلك الكتاب',
            textImlaei: 'ذلك الكتاب',
          ),
        );
    await lastRead.saveAyahId(8);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    required bool selectCity,
    Locale locale = const Locale('ar'),
  }) async {
    if (selectCity) await city.select(cairoCity);
    final cubit = HomeCubit(
      lastRead: lastRead,
      ayahs: ayahs,
      prayer: FakePrayerTimeService(),
      city: city,
    );
    addTearDown(cubit.close);
    await cubit.start();

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => BlocProvider<HomeCubit>.value(
            value: cubit,
            child: const HomeScreen(),
          ),
        ),
        GoRoute(
          path: '/quran/reader',
          builder: (context, state) =>
              Scaffold(body: Center(child: Text('reader-pushed ${state.uri}'))),
        ),
        GoRoute(
          path: '/prayer-times/next',
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('countdown-pushed'))),
        ),
      ],
    );

    await tester.pumpWidget(routedAppShell(router: router, locale: locale));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
  }

  testWidgets('without a city the standalone continue card opens the reader', (
    tester,
  ) async {
    await pumpHome(tester, selectCity: false);

    expect(find.text('لم تُحدَّد مدينة بعد'), findsOneWidget);
    expect(find.text('﴿٥﴾ متابعة القراءة'), findsOneWidget);

    await tester.tap(find.text('﴿٥﴾ متابعة القراءة'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.textContaining('surah=2&ayah=5'), findsOneWidget);
  });

  testWidgets('the panel continue row opens the reader', (tester) async {
    await pumpHome(tester, selectCity: true);

    await tester.tap(find.text('﴿٥﴾ متابعة القراءة'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.textContaining('surah=2&ayah=5'), findsOneWidget);
  });

  testWidgets('the panel prayer body opens the next-prayer countdown', (
    tester,
  ) async {
    await pumpHome(tester, selectCity: true);

    final panel = find.byType(Card).first;
    await tester.tap(find.descendant(of: panel, matching: find.text('فجر')));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('countdown-pushed'), findsOneWidget);
  });

  testWidgets('the prayer body shows the English city name in en', (
    tester,
  ) async {
    await pumpHome(tester, selectCity: true, locale: const Locale('en'));

    expect(find.text('Cairo'), findsWidgets);
  });
}

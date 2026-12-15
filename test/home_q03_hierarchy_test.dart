import 'package:drift/drift.dart' show Value;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/theme/app_theme.dart';
import 'package:quran_yahdi/core/widgets/service_tile.dart';
import 'package:quran_yahdi/features/home/presentation/home_cubit.dart';
import 'package:quran_yahdi/features/home/presentation/home_screen.dart';
import 'package:quran_yahdi/features/prayer/data/city_repository.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/last_read_repository.dart';

import 'support/fakes.dart';
import 'support/host.dart';
import 'support/prayer_fixtures.dart' show FakePrayerTimeService;
import 'support/test_db.dart';

/// Q03 (G1): the curated top block and daily ayah stay first, the
/// last-recitation entry appears only with a saved position, and the retained
/// 16-tile grid keeps its order at the design tile spacing.
const _labels = <String>[
  'القرآن الكريم',
  'التلاوات',
  'العلامات المرجعية',
  'آيات لشعورك',
  'مواقيت الصلاة',
  'القبلة',
  'الأذكار',
  'السبحة',
  'الأدعية والرقية',
  'تتبع العبادات',
  'رمضان',
  'المكتبة',
  'الزكاة',
  'التقويم الهجري',
  'أسماء الله الحسنى',
  'الإعدادات',
];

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
    await city.select(cairoCity);
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    bool savedPosition = false,
    ThemeData? theme,
    double? textScale,
  }) async {
    if (savedPosition) {
      await lastRead.saveAyahId(8);
    }
    final cubit = HomeCubit(
      lastRead: lastRead,
      ayahs: ayahs,
      prayer: FakePrayerTimeService(),
      city: city,
    );
    addTearDown(cubit.close);
    await cubit.start();
    await pumpAppHost(
      tester,
      wrap: (app) => BlocProvider<HomeCubit>.value(value: cubit, child: app),
      home: const HomeScreen(),
      theme: theme,
      textScale: textScale,
    );
  }

  testWidgets('no saved position: no last-recitation entry is rendered', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.textContaining('متابعة القراءة'), findsNothing);
    // The prayer panel still renders without the reading row.
    expect(find.text('الصلاة القادمة'), findsOneWidget);
  });

  testWidgets('saved position: entry shows above the retained grid', (
    tester,
  ) async {
    await pumpHome(tester, savedPosition: true);

    expect(find.text('البقرة'), findsOneWidget);
    expect(find.text('﴿٥﴾ متابعة القراءة'), findsOneWidget);
    expect(find.byType(ServiceTile), findsNWidgets(16));

    // Reading order: continue entry, then the first section header, then
    // the first tile of the grid.
    final continueDy = tester.getTopLeft(find.text('البقرة')).dy;
    final headerDy = tester.getTopLeft(find.text('القرآن والاستماع')).dy;
    final firstTileDy = tester.getTopLeft(find.text(_labels.first)).dy;
    expect(continueDy, lessThan(headerDy));
    expect(headerDy, lessThan(firstTileDy));

    // Grid order is the shipped destination order, row by row.
    final rendered = <String>[
      for (final tile in find.byType(ServiceTile).evaluate())
        (tile.widget as ServiceTile).label,
    ];
    expect(rendered, _labels);
  });

  testWidgets('grid tiles use the design spacing and min height', (
    tester,
  ) async {
    await pumpHome(tester, savedPosition: true);

    final tiles = find.byType(ServiceTile).evaluate().toList();
    // RTL row: first tile is rightmost; the gap to its neighbour is the
    // design grid gap (AppSpacing.md = 12), not the old tight 8.
    final firstSize = tester.getSize(find.byWidget(tiles[0].widget));
    final firstLeft = tester.getTopLeft(find.byWidget(tiles[0].widget)).dx;
    final secondSize = tester.getSize(find.byWidget(tiles[1].widget));
    final secondLeft = tester.getTopLeft(find.byWidget(tiles[1].widget)).dx;
    final gap = firstLeft - (secondLeft + secondSize.width);
    expect(gap, closeTo(12, 0.5));
    expect(firstSize.height, greaterThanOrEqualTo(112));
    expect(secondSize.height, greaterThanOrEqualTo(112));
  });

  testWidgets('dark theme at textScale 2.0: no overflow, labels intact', (
    tester,
  ) async {
    await pumpHome(
      tester,
      savedPosition: true,
      theme: AppTheme.dark,
      textScale: 2.0,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('﴿٥﴾ متابعة القراءة'), findsOneWidget);
    for (final label in _labels) {
      expect(find.text(label), findsOneWidget, reason: 'missing tile: $label');
    }
  });
}

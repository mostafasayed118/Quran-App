import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/last_read_repository.dart';
import 'package:quran_yahdi/features/quran/data/page_anchor_repository.dart';
import 'package:quran_yahdi/features/quran/data/uthmani_text_source.dart';
import 'package:quran_yahdi/features/quran/presentation/reader/reader_cubit.dart';
import 'package:quran_yahdi/features/quran/presentation/reader/reader_screen.dart';
import 'package:quran_yahdi/features/quran/presentation/reader/reader_settings_cubit.dart';
import 'package:quran_yahdi/features/quran/presentation/reader/reader_state.dart';
import 'package:quran_yahdi/features/recitation/data/audio_downloader.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_repository.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_cubit.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_state.dart';

import 'support/fake_playback_service.dart';
import 'support/host.dart';
import 'support/test_db.dart';

class _TeardownSafeAyahRepository extends AyahRepository {
  _TeardownSafeAyahRepository(super.db);

  @override
  Stream<Set<int>> watchBookmarkedIds() =>
      Stream<Set<int>>.value(const <int>{});
}

class _FakeUthmani implements UthmaniTextSource {
  @override
  Future<String?> forAyah(int surahId, int ayah) async => 'آيَةٌ $ayah';

  @override
  Future<Map<int, String>> forSurah(int surahId) async => {
    for (var i = 1; i <= 12; i++) i: 'آيَةٌ $i',
  };
}

void main() {
  late AppDatabase db;
  late PlaybackCubit playback;

  setUp(() async {
    db = newTestDb();
    await db
        .into(db.surahs)
        .insert(
          SurahsCompanion.insert(
            id: const Value(2),
            nameAr: 'البقرة',
            nameEn: 'Al-Baqarah',
            revelationType: 'madinah',
            ayahCount: 12,
            pagesStart: 2,
            pagesEnd: 3,
          ),
        );
    await db
        .into(db.reciters)
        .insert(
          RecitersCompanion.insert(
            id: '51-53',
            reciterName: 'عبدالباسط عبدالصمد',
            moshafName: 'حفص مرتل',
            server: 'https://server.mp3quran.net/mp3',
            surahList: '1,2',
            surahTotal: 114,
          ),
        );
    await db.batch(
      (batch) => batch.insertAll(db.ayahs, [
        for (var i = 1; i <= 12; i++)
          AyahsCompanion.insert(
            id: Value(100 + i),
            surahId: 2,
            numberInSurah: i,
            juz: 1,
            page: i <= 6 ? 2 : 3,
            textUthmani: 'آيَةٌ $i',
            textImlaei: 'آية $i',
          ),
      ]),
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<ReaderCubit> pumpReader(
    WidgetTester tester, {
    int initialAyah = 0,
  }) async {
    final cubit = ReaderCubit(
      ayahRepository: _TeardownSafeAyahRepository(db),
      lastReadRepository: LastReadRepository(db),
      surahId: 2,
      initialAyah: initialAyah,
      uthmani: _FakeUthmani(),
      pageAnchors: PageAnchorRepository(db),
    );
    addTearDown(cubit.close);
    await cubit.start();

    playback = PlaybackCubit(
      service: FakePlaybackService(),
      reciters: ReciterRepository(db),
      downloader: AudioDownloader(
        db,
        audioRootResolver: () async => Directory.systemTemp,
      ),
    );
    addTearDown(playback.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ReaderCubit>.value(value: cubit),
          BlocProvider<PlaybackCubit>.value(value: playback),
        ],
        child: appShell(home: const ReaderScreen()),
      ),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
    return cubit;
  }

  Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 10),
  );

  testWidgets('the font sheet previews and commits both sliders', (
    tester,
  ) async {
    await pumpReader(tester);

    // The settings provider lives inside the reader route, below the root
    // navigator the sheet mounts on, so read it from the button element.
    final settings = tester
        .element(find.byTooltip('حجم الخط'))
        .read<ReaderSettingsCubit>();
    await tester.tap(find.byTooltip('حجم الخط'));
    await settle(tester);
    expect(find.byType(Slider), findsNWidgets(2));
    final fontBefore = settings.state.fontScale;
    final heightBefore = settings.state.lineHeight;

    await tester.drag(find.byType(Slider).first, const Offset(80, 0));
    await settle(tester);
    expect(settings.state.fontScale, isNot(fontBefore));

    await tester.drag(find.byType(Slider).at(1), const Offset(60, 0));
    await settle(tester);
    expect(settings.state.lineHeight, isNot(heightBefore));

    await tester.tapAt(const Offset(400, 40));
    await settle(tester);
    expect(find.byType(Slider), findsNothing);
  });

  testWidgets('the narrow menu toggles mode and opens the font sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = await pumpReader(tester);

    await tester.tap(find.byIcon(Icons.more_vert));
    await settle(tester);
    expect(find.text('وضع المصحف'), findsOneWidget);
    await tester.tap(find.text('وضع المصحف'));
    await settle(tester);
    expect((cubit.state as ReaderReady).mode, ReaderMode.mushaf);

    await tester.tap(find.byIcon(Icons.more_vert));
    await settle(tester);
    expect(find.text('وضع الآيات'), findsOneWidget);
    await tester.tap(find.text('حجم الخط'));
    await settle(tester);
    expect(find.byType(Slider), findsNWidgets(2));

    await tester.tapAt(const Offset(180, 40));
    await settle(tester);
    expect(find.byType(Slider), findsNothing);
  });

  testWidgets('the listen action starts playback for the surah', (
    tester,
  ) async {
    await pumpReader(tester);

    await tester.tap(find.byTooltip('استمع للسورة'));
    for (var i = 0; i < 60 && playback.state is! PlaybackPlaying; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    // Bounded pumps only: the playing mini player animates continuously,
    // so pumpAndSettle would never settle here.
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(playback.state, isA<PlaybackPlaying>());
    expect((playback.state as PlaybackPlaying).surahNumber, 2);
  });

  testWidgets('a page with no anchor reports the invalid-page toast', (
    tester,
  ) async {
    await pumpReader(tester);

    await tester.tap(find.byTooltip('الانتقال إلى صفحة'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '604');
    await tester.tap(find.widgetWithText(FilledButton, 'انتقال'));
    await settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('صفحة غير موجودة'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
  });

  testWidgets('a resolved page pushes the reader route without a handler', (
    tester,
  ) async {
    final cubit = ReaderCubit(
      ayahRepository: _TeardownSafeAyahRepository(db),
      lastReadRepository: LastReadRepository(db),
      surahId: 2,
      initialAyah: 0,
      uthmani: _FakeUthmani(),
      pageAnchors: PageAnchorRepository(db),
    );
    addTearDown(cubit.close);
    await cubit.start();
    playback = PlaybackCubit(
      service: FakePlaybackService(),
      reciters: ReciterRepository(db),
      downloader: AudioDownloader(
        db,
        audioRootResolver: () async => Directory.systemTemp,
      ),
    );
    addTearDown(playback.close);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider<ReaderCubit>.value(value: cubit),
              BlocProvider<PlaybackCubit>.value(value: playback),
            ],
            child: const ReaderScreen(),
          ),
        ),
        GoRoute(
          path: '/quran/reader',
          builder: (context, state) =>
              Scaffold(body: Center(child: Text('pushed ${state.uri}'))),
        ),
      ],
    );

    await tester.pumpWidget(routedAppShell(router: router));
    await settle(tester);

    await tester.tap(find.byTooltip('الانتقال إلى صفحة'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '3');
    await tester.tap(find.widgetWithText(FilledButton, 'انتقال'));
    await settle(tester);

    expect(find.textContaining('surah=2&ayah=7'), findsOneWidget);
  });

  testWidgets('the mushaf pager opens on the requested ayah page', (
    tester,
  ) async {
    final cubit = await pumpReader(tester, initialAyah: 8);

    cubit.toggleMode();
    await settle(tester);

    final pager = tester.widget<PageView>(find.byType(PageView));
    expect(pager.controller?.page, 1);
  });
}

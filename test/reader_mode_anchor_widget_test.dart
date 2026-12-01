import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/last_read_repository.dart';
import 'package:quran_yahdi/features/quran/data/uthmani_text_source.dart';
import 'package:quran_yahdi/features/quran/presentation/reader/reader_cubit.dart';
import 'package:quran_yahdi/features/quran/presentation/reader/reader_screen.dart';
import 'package:quran_yahdi/features/quran/presentation/reader/reader_state.dart';
import 'package:quran_yahdi/features/recitation/data/audio_downloader.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_repository.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_cubit.dart';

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

  Future<ReaderCubit> pumpReader(WidgetTester tester) async {
    final cubit = ReaderCubit(
      ayahRepository: _TeardownSafeAyahRepository(db),
      lastReadRepository: LastReadRepository(db),
      surahId: 2,
      initialAyah: 0,
      uthmani: _FakeUthmani(),
    );
    addTearDown(cubit.close);
    await cubit.start();

    final playback = PlaybackCubit(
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

  testWidgets('verses -> mushaf -> verses keeps the live anchor', (
    tester,
  ) async {
    final cubit = await pumpReader(tester);
    expect((cubit.state as ReaderReady).currentAyahId, 101);

    // Move the live anchor off the first ayah, as scrolling would.
    await cubit.onVisibleAyah(107);

    await tester.tap(find.byTooltip('وضع المصحف'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
    expect((cubit.state as ReaderReady).mode, ReaderMode.mushaf);
    expect((cubit.state as ReaderReady).currentAyahId, 107);

    await tester.tap(find.byTooltip('وضع الآيات'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
    final after = cubit.state as ReaderReady;
    expect(after.mode, ReaderMode.verses);

    // The list must reopen on the ayah the cubit preserved, not on the
    // surah intro (item 0).
    final expected = after.ayahs
        .firstWhere((ayah) => ayah.id == after.currentAyahId)
        .displayText;
    expect(find.text(expected).hitTestable(), findsOneWidget);
    expect(find.text('سُورَةُ البقرة').hitTestable(), findsNothing);
  });
}

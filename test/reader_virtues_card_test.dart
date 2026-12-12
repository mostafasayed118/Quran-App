import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/domain/surah_virtue.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/last_read_repository.dart';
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

class _FakeVirtue implements SurahVirtueSource {
  @override
  Future<SurahVirtue?> forSurah(int surahId) async => surahId == 2
      ? const SurahVirtue(
          surah: 2,
          hadith: 5009,
          narratorAr: 'أبي مسعود الأنصاري',
          narratorEn: "Abu Mas'ud al-Ansari",
          text: 'مَنْ قَرَأَ بِالآيَتَيْنِ مِنْ آخِرِ سُورَةِ الْبَقَرَةِ فِي لَيْلَةٍ كَفَتَاهُ',
        )
      : null;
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
            ayahCount: 1,
            pagesStart: 2,
            pagesEnd: 2,
          ),
        );
    await db
        .into(db.ayahs)
        .insert(
          AyahsCompanion.insert(
            id: const Value(8),
            surahId: 2,
            numberInSurah: 1,
            juz: 1,
            page: 2,
            textUthmani: 'الم',
            textImlaei: 'الم',
          ),
        );
  });

  Future<ReaderCubit> pumpReader(
    WidgetTester tester, {
    SurahVirtueSource? virtues,
  }) async {
    final cubit = ReaderCubit(
      ayahRepository: _TeardownSafeAyahRepository(db),
      lastReadRepository: LastReadRepository(db),
      surahId: 2,
      initialAyah: 0,
      virtues: virtues,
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
      appShell(
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ReaderCubit>.value(value: cubit),
            BlocProvider<PlaybackCubit>.value(value: playback),
          ],
          child: const ReaderScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
    return cubit;
  }

  testWidgets('the verified virtue renders after the last ayah', (
    tester,
  ) async {
    final cubit = await pumpReader(tester, virtues: _FakeVirtue());

    await tester.scrollUntilVisible(
      find.byKey(const Key('reader-surah-virtue')),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.byKey(const Key('reader-surah-virtue')), findsOneWidget);
    expect(find.textContaining('مَنْ قَرَأَ بِالآيَتَيْنِ'), findsOneWidget);
    expect(
      find.text('رواه البخاري (٥٠٠٩) عن أبي مسعود الأنصاري'),
      findsOneWidget,
    );
    // The virtue item must not move the reading anchor off the last ayah.
    expect((cubit.state as ReaderReady).currentAyahId, 8);
  });

  testWidgets('without a curated virtue the card is absent', (tester) async {
    await pumpReader(tester);

    expect(find.byKey(const Key('reader-surah-virtue')), findsNothing);
  });
}

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/recitation/data/audio_downloader.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_repository.dart';
import 'package:quran_yahdi/features/recitation/presentation/downloads/downloads_cubit.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_cubit.dart';
import 'package:quran_yahdi/features/recitation/presentation/reciter_surahs/reciter_surahs_cubit.dart';
import 'package:quran_yahdi/features/recitation/presentation/reciter_surahs/reciter_surahs_screen.dart';

import 'support/fake_playback_service.dart';
import 'support/host.dart';
import 'support/test_db.dart';

void main() {
  late AppDatabase db;
  late Directory tempRoot;

  setUp(() async {
    db = newTestDb();
    tempRoot = await Directory.systemTemp.createTemp('qy_filter_test');
    await db
        .into(db.reciters)
        .insert(
          RecitersCompanion.insert(
            id: '51-53',
            reciterName: 'عبدالباسط عبدالصمد',
            moshafName: 'حفص عن عاصم - مرتل',
            server: 'https://server.mp3quran.net/mp3',
            surahList: '1,2',
            surahTotal: 114,
          ),
        );
  });

  tearDown(() async {
    await tempRoot.delete(recursive: true);
  });

  Future<void> pumpHost(WidgetTester tester) async {
    final repo = _FilterReciterRepository(db);
    final downloads = _FilterDownloadsCubit(db, tempRoot);
    addTearDown(downloads.close);
    final playback = PlaybackCubit(
      service: FakePlaybackService(),
      reciters: repo,
      downloader: AudioDownloader(db, audioRootResolver: () async => tempRoot),
    );
    addTearDown(playback.close);
    final surahs = ReciterSurahsCubit(
      reciters: repo,
      downloads: downloads,
      rowId: '51-53',
    );
    addTearDown(surahs.close);
    await surahs.start();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<PlaybackCubit>.value(value: playback),
          BlocProvider<DownloadsCubit>.value(value: downloads),
          BlocProvider<ReciterSurahsCubit>.value(value: surahs),
        ],
        child: appShell(home: const ReciterSurahsScreen()),
      ),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
  }

  testWidgets('the downloaded-only chip narrows the list to done surahs', (
    tester,
  ) async {
    final dir = Directory('${tempRoot.path}/audio/51-53')
      ..createSync(recursive: true);
    final file = File('${dir.path}/001.mp3')..writeAsBytesSync([1, 2, 3]);
    await db
        .into(db.downloads)
        .insert(
          DownloadsCompanion.insert(
            reciterId: '51-53',
            surahId: 1,
            status: 'done',
            path: file.path,
            bytes: const Value(3),
          ),
        );

    await pumpHost(tester);
    expect(find.text('الفاتحة'), findsOneWidget);
    expect(find.text('البقرة'), findsOneWidget);

    await tester.tap(find.text('المنزّلة فقط'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('الفاتحة'), findsOneWidget);
    expect(find.text('البقرة'), findsNothing);

    await tester.tap(find.text('المنزّلة فقط'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('الفاتحة'), findsOneWidget);
    expect(find.text('البقرة'), findsOneWidget);
  });
}

class _FilterReciterRepository extends ReciterRepository {
  _FilterReciterRepository(super.db);

  @override
  Future<ReciterRow?> byId(String rowId) async => const ReciterRow(
    id: '51-53',
    reciterName: 'عبدالباسط عبدالصمد',
    moshafName: 'حفص عن عاصم - مرتل',
    server: 'https://server.mp3quran.net/mp3',
    surahList: '1,2',
    surahTotal: 114,
  );

  @override
  Future<Map<int, String>> surahNamesFor(List<int> surahIds) async => {
    1: 'الفاتحة',
    2: 'البقرة',
  };

  @override
  Future<Map<int, String>> ayahTeasersFor(List<int> surahIds) async => {
    1: 'الم',
    2: 'ذلك الكتاب',
  };

  @override
  Future<void> selectMoshaf(String rowId) async {}
}

class _FilterDownloadsCubit extends DownloadsCubit {
  _FilterDownloadsCubit(AppDatabase db, Directory tempRoot)
    : super(
        downloader: AudioDownloader(
          db,
          dio: Dio(),
          audioRootResolver: () async => tempRoot,
        ),
        reciters: _FilterReciterRepository(db),
      );
}

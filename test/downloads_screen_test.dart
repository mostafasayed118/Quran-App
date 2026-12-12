import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/recitation/data/audio_downloader.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_info_source.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_repository.dart';
import 'package:quran_yahdi/features/recitation/domain/reciter_info.dart';
import 'package:quran_yahdi/features/recitation/presentation/downloads/downloads_cubit.dart';
import 'package:quran_yahdi/features/recitation/presentation/downloads/downloads_screen.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_cubit.dart';

import 'support/controllable_playback_service.dart';
import 'support/host.dart';
import 'support/test_db.dart';

class _NoReciters implements ReciterInfoSource {
  @override
  Future<ReciterInfo?> defaultReciter() async => null;
}

/// Playback-path downloader double: the registry answers from memory so the
/// tap-to-play chain is microtask-only inside the widget test (real drift
/// and file futures cannot complete under fake-clock pumps).
class _ImmediateDownloader extends AudioDownloader {
  _ImmediateDownloader(
    super.db, {
    required Future<Directory> Function() root,
    required this.path,
  }) : super(serverTrustCheck: (_) => true, audioRootResolver: root);

  final String path;

  @override
  Future<String?> downloadedPath(String rowId, int surahNumber) async => path;

  @override
  Future<bool> verifyDownloadedAt(
    String rowId,
    int surahNumber,
    String path,
  ) async => true;
}

void main() {
  late AppDatabase db;
  late Directory tempRoot;

  setUp(() async {
    db = newTestDb();
    tempRoot = await Directory.systemTemp.createTemp('qy_downloads_screen');
    await db
        .into(db.reciters)
        .insert(
          RecitersCompanion.insert(
            id: '51-53',
            reciterName: 'عبدالباسط عبدالصمد',
            moshafName: 'حفص عن عاصم - مرتل',
            server: 'https://server.mp3quran.net',
            surahList: '1',
            surahTotal: 114,
          ),
        );
    await db
        .into(db.surahs)
        .insert(
          SurahsCompanion.insert(
            id: const Value(1),
            nameAr: 'الفاتحة',
            nameEn: 'Al-Fatihah',
            revelationType: 'makki',
            ayahCount: 7,
            pagesStart: 1,
            pagesEnd: 1,
          ),
        );
  });

  tearDown(() async {
    await tempRoot.delete(recursive: true);
  });

  Future<void> insertDone({int bytes = 1572864}) async {
    await db
        .into(db.downloads)
        .insert(
          DownloadsCompanion.insert(
            reciterId: '51-53',
            surahId: 1,
            status: 'done',
            path:
                '${tempRoot.path}${Platform.pathSeparator}audio'
                '${Platform.pathSeparator}51-53'
                '${Platform.pathSeparator}001.mp3',
            bytes: Value(bytes),
          ),
        );
  }

  Future<DownloadsCubit> pumpScreen(
    WidgetTester tester, {
    PlaybackCubit? playback,
  }) async {
    final cubit = DownloadsCubit(
      downloader: AudioDownloader(
        db,
        serverTrustCheck: (_) => true,
        audioRootResolver: () async => tempRoot,
      ),
      reciters: ReciterRepository(db),
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<DownloadsCubit>.value(value: cubit),
          if (playback != null)
            BlocProvider<PlaybackCubit>.value(value: playback),
        ],
        child: appShell(home: const DownloadsScreen()),
      ),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
    return cubit;
  }

  testWidgets('nothing installed shows the empty state', (tester) async {
    await pumpScreen(tester);

    expect(find.text('لا توجد تلاوات منزّلة بعد'), findsOneWidget);
    expect(find.byIcon(Icons.download_done_outlined), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('an installed row renders the reciter, the surah and the size', (
    tester,
  ) async {
    await insertDone();
    await pumpScreen(tester);

    expect(find.text('الفاتحة'), findsOneWidget);
    expect(find.textContaining('عبدالباسط عبدالصمد'), findsOneWidget);
    expect(find.textContaining('١.٥'), findsOneWidget);
    expect(find.text('لا توجد تلاوات منزّلة بعد'), findsNothing);
  });

  testWidgets('delete asks first and cancelling keeps the row', (tester) async {
    await insertDone();
    await pumpScreen(tester);

    await tester.tap(find.byTooltip('حذف'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('سيُحذف هذا الملف من جهازك.'), findsOneWidget);

    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('الفاتحة'), findsOneWidget);
    expect(find.text('سيُحذف هذا الملف من جهازك.'), findsNothing);
    final rows = await db.select(db.downloads).get();
    expect(rows, hasLength(1), reason: 'a cancelled delete keeps the file row');
  });

  testWidgets('tapping a downloaded row starts playback of that surah', (
    tester,
  ) async {
    await insertDone();
    // The playback downloader double answers from memory, so no real file
    // or drift IO sits inside this widget test body.
    final file = File(
      '${tempRoot.path}${Platform.pathSeparator}audio'
      '${Platform.pathSeparator}51-53'
      '${Platform.pathSeparator}001.mp3',
    );
    final service = ControllablePlaybackService();
    final playback = PlaybackCubit(
      service: service,
      reciters: _NoReciters(),
      downloader: _ImmediateDownloader(
        db,
        root: () async => tempRoot,
        path: file.path,
      ),
    );
    await pumpScreen(tester, playback: playback);

    await tester.tap(find.text('الفاتحة'));
    for (var i = 0; i < 20 && service.loaded.isEmpty; i++) {
      await tester.pump();
    }

    expect(service.loaded, hasLength(1));
    expect(service.loaded.single.path, file.path);

    // Closing cancels the bound player subscriptions; those cancel
    // futures only complete on a real event-loop turn.
    await tester.runAsync(() async {
      await playback.close();
      await service.playing.close();
      await service.positionCtrl.close();
      await service.durationCtrl.close();
    });
  });

  testWidgets('a row with an unresolvable server shows an error, not silence', (
    tester,
  ) async {
    await db
        .into(db.downloads)
        .insert(
          DownloadsCompanion.insert(
            reciterId: '99-99',
            surahId: 1,
            status: 'done',
            path:
                '${tempRoot.path}${Platform.pathSeparator}audio'
                '${Platform.pathSeparator}99-99'
                '${Platform.pathSeparator}001.mp3',
            bytes: const Value(1024),
          ),
        );
    final service = ControllablePlaybackService();
    addTearDown(() async {
      await service.playing.close();
      await service.positionCtrl.close();
      await service.durationCtrl.close();
    });
    final playback = PlaybackCubit(
      service: service,
      reciters: _NoReciters(),
      downloader: AudioDownloader(
        db,
        serverTrustCheck: (_) => true,
        audioRootResolver: () async => tempRoot,
      ),
    );
    addTearDown(playback.close);
    await pumpScreen(tester, playback: playback);

    await tester.tap(find.text('الفاتحة'));
    await tester.pump();

    expect(service.loaded, isEmpty);
    expect(find.textContaining('حدث خطأ'), findsOneWidget);
  });
}

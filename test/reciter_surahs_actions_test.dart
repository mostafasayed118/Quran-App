import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/recitation/data/audio_downloader.dart';
import 'package:quran_yahdi/features/recitation/data/recitation_keys.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_repository.dart';
import 'package:quran_yahdi/features/recitation/domain/download_status.dart';
import 'package:quran_yahdi/features/recitation/presentation/downloads/downloads_cubit.dart';
import 'package:quran_yahdi/features/recitation/presentation/downloads/downloads_state.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_cubit.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_state.dart';
import 'package:quran_yahdi/features/recitation/presentation/reciter_surahs/reciter_surahs_cubit.dart';
import 'package:quran_yahdi/features/recitation/presentation/reciter_surahs/reciter_surahs_screen.dart';

import 'support/fake_playback_service.dart';
import 'support/host.dart';
import 'support/test_db.dart';

class _FakeReciters extends ReciterRepository {
  _FakeReciters(
    super.db, {
    this.surahListCsv = '1,2',
    this.names = const {1: 'الفاتحة', 2: 'البقرة'},
    this.selectFails = false,
  });

  final String surahListCsv;
  final Map<int, String> names;
  final bool selectFails;
  final List<String> selected = [];

  @override
  Future<ReciterRow?> byId(String rowId) async => ReciterRow(
    id: '51-53',
    reciterName: 'عبدالباسط عبدالصمد',
    moshafName: 'حفص مرتل',
    server: 'https://server.mp3quran.net/mp3',
    surahList: surahListCsv,
    surahTotal: 114,
  );

  @override
  Future<Map<int, String>> surahNamesFor(List<int> surahIds) async => {
    for (final id in surahIds)
      if (names.containsKey(id)) id: names[id]!,
  };

  @override
  Future<Map<int, String>> ayahTeasersFor(List<int> surahIds) async => {};

  @override
  Future<void> selectMoshaf(String rowId) async {
    selected.add(rowId);
    if (selectFails) throw StateError('write failed');
  }
}

class _FakeDownloads extends DownloadsCubit {
  _FakeDownloads(AppDatabase db, Directory root, _FakeReciters repo)
    : super(
        downloader: AudioDownloader(db, audioRootResolver: () async => root),
        reciters: repo,
      );

  int enqueueAllCount = 2;
  bool seedFailedRow = false;
  final List<(String, int)> enqueueCalls = [];
  final List<(String, List<int>)> enqueueAllCalls = [];

  @override
  Future<void> refreshDone() async {
    if (!seedFailedRow) return super.refreshDone();
    emit(
      state.copyWith(
        items: {
          downloadKey('51-53', 1): const DownloadItem(
            status: DownloadStatus.failed,
          ),
        },
      ),
    );
  }

  @override
  Future<void> enqueue(String rowId, int surahNumber) async {
    enqueueCalls.add((rowId, surahNumber));
  }

  @override
  Future<int> enqueueAll(String rowId, Iterable<int> surahNumbers) async {
    enqueueAllCalls.add((rowId, surahNumbers.toList()));
    return enqueueAllCount;
  }
}

void main() {
  late AppDatabase db;
  late Directory tempRoot;

  setUp(() async {
    db = newTestDb();
    tempRoot = await Directory.systemTemp.createTemp('qy_actions_test');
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
  });

  tearDown(() async {
    await tempRoot.delete(recursive: true);
    await db.close();
  });

  Future<
    ({PlaybackCubit playback, _FakeDownloads downloads, _FakeReciters repo})
  >
  pumpHost(
    WidgetTester tester, {
    Map<int, String> names = const {1: 'الفاتحة', 2: 'البقرة'},
    String surahListCsv = '1,2',
    bool selectFails = false,
    int enqueueAllCount = 2,
    bool seedFailedRow = false,
  }) async {
    final repo = _FakeReciters(
      db,
      surahListCsv: surahListCsv,
      names: names,
      selectFails: selectFails,
    );
    final downloads = _FakeDownloads(db, tempRoot, repo)
      ..enqueueAllCount = enqueueAllCount
      ..seedFailedRow = seedFailedRow;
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
    return (playback: playback, downloads: downloads, repo: repo);
  }

  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('download all queues the surahs and confirms the count', (
    tester,
  ) async {
    final host = await pumpHost(tester);

    await tester.tap(find.byTooltip('تنزيل كل السور'));
    await flush(tester);

    expect(host.downloads.enqueueAllCalls, hasLength(1));
    expect(host.downloads.enqueueAllCalls.single.$1, '51-53');
    expect(host.downloads.enqueueAllCalls.single.$2, [1, 2]);
    expect(find.textContaining('تنزيل'), findsWidgets);
  });

  testWidgets('download all with nothing new reports the info toast', (
    tester,
  ) async {
    await pumpHost(tester, enqueueAllCount: 0);

    await tester.tap(find.byTooltip('تنزيل كل السور'));
    await flush(tester);

    expect(find.text('كل السور منزّلة بالفعل'), findsOneWidget);
  });

  testWidgets('setting the default reciter confirms on success', (
    tester,
  ) async {
    final host = await pumpHost(tester);

    await tester.tap(find.byTooltip('تعيين كقارئ افتراضي'));
    await flush(tester);

    expect(host.repo.selected, ['51-53']);
    expect(find.text('تم تعيينه قارئك الافتراضي'), findsOneWidget);
  });

  testWidgets('setting the default reciter reports a failed write', (
    tester,
  ) async {
    await pumpHost(tester, selectFails: true);

    await tester.tap(find.byTooltip('تعيين كقارئ افتراضي'));
    await flush(tester);

    expect(find.textContaining('عذرًا، حدث خطأ'), findsOneWidget);
  });

  testWidgets('missing surah names fall back to the numbered label', (
    tester,
  ) async {
    await pumpHost(tester, names: const {});

    expect(find.text('سورة ١'), findsOneWidget);
    expect(find.text('سورة ٢'), findsOneWidget);
  });

  testWidgets('downloaded-only with nothing downloaded shows its empty text', (
    tester,
  ) async {
    await pumpHost(tester);

    await tester.tap(find.text('المنزّلة فقط'));
    await flush(tester);

    expect(find.text('لا توجد سور منزّلة لهذا القارئ'), findsOneWidget);
  });

  testWidgets('a reciter with no surahs shows the no-results text', (
    tester,
  ) async {
    await pumpHost(tester, surahListCsv: '');

    expect(find.text('لا نتائج مطابقة'), findsOneWidget);
  });

  testWidgets('the failed row retry re-enqueues that surah', (tester) async {
    final host = await pumpHost(tester, seedFailedRow: true);

    await tester.tap(find.byTooltip('أعِد المحاولة'));
    await flush(tester);

    expect(host.downloads.enqueueCalls, [('51-53', 1)]);
  });

  testWidgets('the row play button starts playback for that surah', (
    tester,
  ) async {
    final host = await pumpHost(tester);

    await tester.tap(find.byTooltip('تشغيل').first);
    for (var i = 0; i < 60 && host.playback.state is! PlaybackPlaying; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(host.playback.state, isA<PlaybackPlaying>());
    expect((host.playback.state as PlaybackPlaying).surahNumber, 1);
  });
}

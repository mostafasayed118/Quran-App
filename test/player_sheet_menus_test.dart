import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/recitation/data/audio_downloader.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_info_source.dart';
import 'package:quran_yahdi/features/recitation/domain/reciter_info.dart';
import 'package:quran_yahdi/features/recitation/playback/playback_service.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_cubit.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_state.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/player_sheet.dart';

import 'support/host.dart';
import 'support/test_db.dart';

class _OneReciter implements ReciterInfoSource {
  @override
  Future<ReciterInfo?> defaultReciter() async => const ReciterInfo(
    id: '1-1',
    reciterName: 'القارئ',
    moshafName: 'حفص',
    server: 'https://server.mp3quran.net/mp3',
    surahList: '1,2',
    surahTotal: 114,
  );
}

class _FakeService implements PlaybackService, SeekablePlaybackService {
  final playingCtrl = StreamController<bool>.broadcast();
  final positionCtrl = StreamController<Duration>.broadcast();
  final durationCtrl = StreamController<Duration?>.broadcast();

  @override
  Stream<bool> playingStream() => playingCtrl.stream;

  @override
  Stream<Duration> positionStream() => positionCtrl.stream;

  @override
  Stream<Duration?> durationStream() => durationCtrl.stream;

  @override
  Future<void> loadAndPlay(PlaybackSource source) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> seek(Duration position) async {}
}

void main() {
  late AppDatabase db;
  late Directory tempRoot;
  late _FakeService service;
  late PlaybackCubit cubit;

  setUp(() async {
    db = newTestDb();
    tempRoot = await Directory.systemTemp.createTemp('qy_player_menus');
    service = _FakeService();
    cubit = PlaybackCubit(
      service: service,
      reciters: _OneReciter(),
      downloader: AudioDownloader(db, audioRootResolver: () async => tempRoot),
      backgroundActive: () => true,
    );
  });

  tearDown(() async {
    await cubit.close();
    await service.playingCtrl.close();
    await service.positionCtrl.close();
    await service.durationCtrl.close();
    if (await tempRoot.exists()) await tempRoot.delete(recursive: true);
    await db.close();
  });

  Future<void> openSheet(WidgetTester tester) async {
    await cubit.playReciter(
      const ReciterInfo(
        id: '1-1',
        reciterName: 'القارئ',
        moshafName: 'حفص',
        server: 'https://server.mp3quran.net/mp3',
        surahList: '1,2',
        surahTotal: 114,
      ),
      1,
      surahName: 'الفاتحة',
    );
    await pumpAppHost(
      tester,
      settle: false,
      home: BlocProvider<PlaybackCubit>.value(
        value: cubit,
        child: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => showPlayerSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    service.durationCtrl.add(const Duration(minutes: 2));
    await tester.pump();
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  PlaybackPlaying playing() => cubit.state as PlaybackPlaying;

  testWidgets('the sleep menu picks a duration and marks it on reopen', (
    tester,
  ) async {
    await openSheet(tester);

    await tester.tap(find.text('مؤقت النوم'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('بدون مؤقت'), findsOneWidget);
    expect(find.text('٣٠ دقيقة'), findsOneWidget);

    await tester.tap(find.text('٣٠ دقيقة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(playing().sleepTimer, const Duration(minutes: 30));

    await tester.tap(find.text('٣٠ دقيقة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final checked = find.byIcon(Icons.check);
    expect(checked, findsWidgets);
    final tile30 = find.widgetWithText(ListTile, '٣٠ دقيقة');
    expect(
      find.descendant(of: tile30, matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
    final tileOff = find.widgetWithText(ListTile, 'بدون مؤقت');
    expect(
      find.descendant(of: tileOff, matching: find.byIcon(Icons.check)),
      findsNothing,
    );

    await tester.tap(find.text('بدون مؤقت'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(playing().sleepTimer, isNull);
  });

  testWidgets('the speed chip cycles to a fractional label', (tester) async {
    await openSheet(tester);

    expect(find.text('١×'), findsOneWidget);
    await tester.tap(find.byType(ActionChip));
    await tester.pump();

    expect(playing().speed, 1.25);
    expect(find.textContaining('×'), findsOneWidget);
  });
}

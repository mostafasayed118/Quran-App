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

const _reciter = ReciterInfo(
  id: '1-1',
  reciterName: 'القارئ',
  moshafName: 'حفص',
  server: 'https://server.mp3quran.net/mp3',
  surahList: '1,2',
  surahTotal: 114,
);

void main() {
  late AppDatabase db;
  late Directory tempRoot;
  late _FakeService service;
  late PlaybackCubit cubit;

  setUp(() async {
    db = newTestDb();
    tempRoot = await Directory.systemTemp.createTemp('qy_player_states');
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
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  testWidgets('playing with no surah name falls back to the surah badge', (
    tester,
  ) async {
    await cubit.playReciter(_reciter, 2);
    await openSheet(tester);
    service.durationCtrl.add(const Duration(minutes: 2));
    service.playingCtrl.add(true);
    service.positionCtrl.add(const Duration(seconds: 5));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('سورة ٢'), findsOneWidget);
    expect(find.text('القارئ'), findsOneWidget);
  });

  testWidgets('paused with no surah name keeps the badge and track', (
    tester,
  ) async {
    await cubit.playReciter(_reciter, 2);
    await openSheet(tester);
    service.durationCtrl.add(const Duration(minutes: 2));
    service.playingCtrl.add(true);
    service.positionCtrl.add(const Duration(seconds: 5));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('سورة ٢'), findsOneWidget);

    service.playingCtrl.add(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('سورة ٢'), findsOneWidget);
    expect(find.text('القارئ'), findsOneWidget);
  });

  testWidgets('a loading track with no surah name shows the badge', (
    tester,
  ) async {
    await cubit.playReciter(_reciter, 2);
    await openSheet(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('سورة ٢'), findsOneWidget);
    expect(find.text('القارئ'), findsOneWidget);
  });
}

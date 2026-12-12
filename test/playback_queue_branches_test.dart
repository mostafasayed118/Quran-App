import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/recitation/data/audio_downloader.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_repository.dart';
import 'package:quran_yahdi/features/recitation/playback/playback_service.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_cubit.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_state.dart';

import 'support/controllable_playback_service.dart';
import 'support/test_db.dart';

class _BranchService extends ControllablePlaybackService
    implements
        TunablePlaybackService,
        SeekablePlaybackService,
        CompletingPlaybackService {
  bool failSpeed = false;
  bool failLoop = false;
  bool failSeek = false;
  bool failPause = false;
  bool failResume = false;
  bool failStop = false;
  Completer<void>? loadGate;
  final completionCtrl = StreamController<void>.broadcast();
  final seeks = <Duration>[];

  @override
  Future<void> loadAndPlay(PlaybackSource source) async {
    final gate = loadGate;
    if (gate != null) await gate.future;
    await super.loadAndPlay(source);
  }

  @override
  Future<void> pause() async {
    if (failPause) throw StateError('pause failed');
    await super.pause();
  }

  @override
  Future<void> resume() async {
    if (failResume) throw StateError('resume failed');
    await super.resume();
  }

  @override
  Future<void> stop() async {
    if (failStop) throw StateError('stop failed');
    await super.stop();
  }

  @override
  Future<void> setSpeed(double speed) async {
    if (failSpeed) throw StateError('speed failed');
  }

  @override
  Future<void> setLoopMode(bool loop) async {
    if (failLoop) throw StateError('loop failed');
  }

  @override
  Future<void> seek(Duration position) async {
    if (failSeek) throw StateError('seek failed');
    seeks.add(position);
  }

  @override
  Stream<void> completionStream() => completionCtrl.stream;
}

void main() {
  late AppDatabase db;
  late Directory tempRoot;
  late _BranchService service;
  late PlaybackCubit cubit;
  late ReciterRow row;

  setUp(() async {
    db = newTestDb();
    tempRoot = await Directory.systemTemp.createTemp('qy_playback_branches');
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
    row = (await ReciterRepository(db).byId('51-53'))!;
    service = _BranchService();
    cubit = PlaybackCubit(
      service: service,
      reciters: ReciterRepository(db),
      downloader: AudioDownloader(db, audioRootResolver: () async => tempRoot),
    );
  });

  tearDown(() async {
    await cubit.close();
    await service.playing.close();
    await service.positionCtrl.close();
    await service.durationCtrl.close();
    await service.completionCtrl.close();
    if (await tempRoot.exists()) await tempRoot.delete(recursive: true);
    await db.close();
  });

  Future<void> tick() async {
    for (var i = 0; i < 4; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> playFirst() async {
    await cubit.playSurah(row, 1);
    expect(cubit.state, isA<PlaybackPlaying>());
  }

  PlaybackPlaying playing() => cubit.state as PlaybackPlaying;
  PlaybackPaused paused() => cubit.state as PlaybackPaused;

  test(
    'a tuning failure during load still lands in the playing state',
    () async {
      service.failSpeed = true;

      await cubit.playSurah(row, 1);

      expect(service.loaded, hasLength(1));
      expect(cubit.state, isA<PlaybackPlaying>());
    },
  );

  test('a speed service failure keeps the new speed in state', () async {
    await playFirst();
    service.failSpeed = true;

    await cubit.setSpeed(1.5);

    expect(playing().speed, 1.5);
  });

  test('a repeat service failure keeps repeat-one in state', () async {
    await playFirst();
    service.failLoop = true;

    await cubit.toggleRepeat();

    expect(playing().repeatMode, PlaybackRepeatMode.one);
  });

  test('a seek failure keeps the playing state', () async {
    await playFirst();
    service.failSeek = true;

    await cubit.seek(const Duration(seconds: 30));

    expect(cubit.state, isA<PlaybackPlaying>());
    expect(service.seeks, isEmpty);
  });

  test('a pause failure keeps the playing state', () async {
    await playFirst();
    service.failPause = true;

    await cubit.toggle();

    expect(cubit.state, isA<PlaybackPlaying>());
  });

  test('a resume failure keeps the paused state', () async {
    await playFirst();
    await cubit.toggle();
    expect(cubit.state, isA<PlaybackPaused>());
    service.failResume = true;

    await cubit.toggle();

    expect(cubit.state, isA<PlaybackPaused>());
  });

  test(
    'a stop failure during a failed load still emits the failed state',
    () async {
      service.loadError = StateError('load failed');
      service.failStop = true;

      await cubit.playSurah(row, 1);

      expect(cubit.state, isA<PlaybackFailed>());
    },
  );

  test('paused position and duration ticks update the paused state', () async {
    await playFirst();
    await cubit.toggle();
    expect(paused().position, Duration.zero);

    service.positionCtrl.add(const Duration(seconds: 7));
    await tick();
    expect(paused().position, const Duration(seconds: 7));

    service.durationCtrl.add(const Duration(minutes: 3));
    await tick();
    expect(paused().duration, const Duration(minutes: 3));
  });

  test('the playing stream pauses and resumes the surah state', () async {
    await playFirst();

    service.playing.add(false);
    await tick();
    expect(cubit.state, isA<PlaybackPaused>());

    service.playing.add(true);
    await tick();
    expect(cubit.state, isA<PlaybackPlaying>());
  });

  test('controls emitted while paused land on the paused state', () async {
    await playFirst();
    await cubit.toggle();

    await cubit.setSpeed(1.75);
    expect(paused().speed, 1.75);

    await cubit.toggleRepeat();
    expect(paused().repeatMode, PlaybackRepeatMode.one);
  });

  test(
    'the sleep timer firing while paused clears without a pause call',
    () async {
      await playFirst();
      await cubit.toggle();
      final pausesBefore = service.pauseCount;

      await cubit.startSleepTimer(const Duration(milliseconds: 30));
      expect(paused().sleepTimer, isNotNull);
      await Future<void>.delayed(const Duration(milliseconds: 150));
      await tick();

      expect(cubit.state, isA<PlaybackPaused>());
      expect(paused().sleepTimer, isNull);
      expect(service.pauseCount, pausesBefore);
    },
  );

  test(
    'a failing sleep pause still pauses the state and clears the timer',
    () async {
      await playFirst();
      service.failPause = true;

      await cubit.startSleepTimer(const Duration(milliseconds: 30));
      await Future<void>.delayed(const Duration(milliseconds: 150));
      await tick();

      expect(cubit.state, isA<PlaybackPaused>());
      expect(paused().sleepTimer, isNull);
    },
  );

  test('completion while paused with repeat-one restarts the track', () async {
    await playFirst();
    await cubit.toggleRepeat();
    await cubit.toggle();
    expect(cubit.state, isA<PlaybackPaused>());
    final loadedBefore = service.loaded.length;

    service.completionCtrl.add(null);
    await tick();
    await tick();

    expect(service.loaded.length, greaterThan(loadedBefore));
    expect(cubit.state, isA<PlaybackPlaying>());
  });

  test('completion in the failed state resets to initial', () async {
    service.loadError = StateError('load failed');
    await cubit.playSurah(row, 1);
    expect(cubit.state, isA<PlaybackFailed>());

    service.completionCtrl.add(null);
    await tick();
    await tick();

    expect(cubit.state, isA<PlaybackInitial>());
  });

  test('a service stream error is logged and changes nothing', () async {
    await playFirst();

    service.playing.addError(StateError('stream broke'));
    await tick();

    expect(cubit.state, isA<PlaybackPlaying>());
  });

  test('queue edges answer from the paused and loading states', () async {
    await playFirst();
    await cubit.toggle();
    expect(cubit.hasNextSurah, isTrue);
    expect(cubit.hasPreviousSurah, isFalse);

    await cubit.toggle();
    await cubit.playSurah(row, 2);
    expect(cubit.hasNextSurah, isFalse);
    expect(cubit.hasPreviousSurah, isTrue);
  });

  test('hasNextSurah answers during loading', () async {
    service.loadGate = Completer<void>();
    final pending = cubit.playSurah(row, 1);
    // The idle and loading states are one freezed variant, told apart by
    // the pending track fields, so wait for the surah number to land.
    for (var i = 0; i < 40; i++) {
      if ((cubit.state as PlaybackLoading).surahNumber == 1) break;
      await Future<void>.delayed(Duration.zero);
    }
    expect((cubit.state as PlaybackLoading).surahNumber, 1);
    expect(cubit.hasNextSurah, isTrue);
    expect(cubit.hasPreviousSurah, isFalse);

    service.loadGate!.complete();
    await pending;
  });
}

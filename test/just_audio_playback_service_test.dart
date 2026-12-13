import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:quran_yahdi/core/l10n/platform_localizations.dart';
import 'package:quran_yahdi/features/recitation/playback/just_audio_playback_service.dart';
import 'package:quran_yahdi/features/recitation/playback/playback_service.dart';

/// Records every call the production service makes on the player and replays
/// scripted stream events, so the delegation in
/// [JustAudioPlaybackService] (stream mapping, source loading, media-item
/// tagging, fire-and-forget play) is exercised without a platform player.
class FakeAudioPlayer implements AudioPlayer {
  final playerStateController = StreamController<PlayerState>.broadcast();
  final durationController = StreamController<Duration?>.broadcast();
  final processingController = StreamController<ProcessingState>.broadcast();

  Object? stopError;
  Object? playError;

  String? filePath;
  Object? fileTag;
  String? url;
  Object? urlTag;
  AudioSource? recordedAudioSource;
  int playCalls = 0;
  int pauseCalls = 0;
  int stopCalls = 0;
  int disposeCalls = 0;
  Duration? seekPosition;
  double? recordedSpeed;
  LoopMode? recordedLoopMode;
  Duration? positionMinPeriod;
  Duration? positionMaxPeriod;

  @override
  Stream<PlayerState> get playerStateStream => playerStateController.stream;

  @override
  Stream<Duration?> get durationStream => durationController.stream;

  @override
  Stream<ProcessingState> get processingStateStream =>
      processingController.stream;

  @override
  Stream<Duration> createPositionStream({
    int steps = 800,
    Duration minPeriod = const Duration(milliseconds: 200),
    Duration maxPeriod = const Duration(milliseconds: 200),
  }) {
    positionMinPeriod = minPeriod;
    positionMaxPeriod = maxPeriod;
    return Stream<Duration>.value(const Duration(seconds: 3));
  }

  @override
  Future<Duration?> setFilePath(
    String path, {
    Duration? initialPosition,
    bool preload = true,
    dynamic tag,
  }) async {
    filePath = path;
    fileTag = tag;
    return null;
  }

  @override
  Future<Duration?> setUrl(
    String u, {
    Map<String, String>? headers,
    Duration? initialPosition,
    bool preload = true,
    dynamic tag,
  }) async {
    url = u;
    urlTag = tag;
    return null;
  }

  @override
  Future<Duration?> setAudioSource(
    AudioSource source, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
  }) async {
    recordedAudioSource = source;
    return null;
  }

  @override
  Future<void> play() async {
    playCalls++;
    if (playError != null) throw playError!;
  }

  @override
  Future<void> pause() async => pauseCalls++;

  @override
  Future<void> seek(Duration? position, {int? index}) async =>
      seekPosition = position;

  @override
  Future<void> setSpeed(double s) async => recordedSpeed = s;

  @override
  Future<void> setLoopMode(LoopMode mode) async => recordedLoopMode = mode;

  @override
  Future<void> stop() async {
    stopCalls++;
    if (stopError != null) throw stopError!;
  }

  @override
  Future<void> dispose() async => disposeCalls++;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} not faked');
}

void main() {
  group('stream mapping', () {
    test('playingStream maps the playing flag of each player state', () async {
      final player = FakeAudioPlayer();
      final service = JustAudioPlaybackService(player);
      final seen = <bool>[];
      final sub = service.playingStream().listen(seen.add);
      addTearDown(sub.cancel);

      player.playerStateController.add(
        PlayerState(true, ProcessingState.ready),
      );
      player.playerStateController.add(
        PlayerState(false, ProcessingState.ready),
      );
      await pumpEventQueue();

      expect(seen, <bool>[true, false]);
    });

    test('durationStream drops the replayed seed value', () async {
      final player = FakeAudioPlayer();
      final service = JustAudioPlaybackService(player);
      final seen = <Duration?>[];
      final sub = service.durationStream().listen(seen.add);
      addTearDown(sub.cancel);

      player.durationController.add(null);
      player.durationController.add(const Duration(seconds: 5));
      await pumpEventQueue();

      expect(seen, <Duration?>[const Duration(seconds: 5)]);
    });

    test('withoutReplaySeed drops exactly the first event', () async {
      final seen = await withoutReplaySeed(
        Stream<Duration?>.fromIterable(<Duration?>[
          null,
          const Duration(seconds: 1),
          const Duration(seconds: 2),
        ]),
      ).toList();
      expect(seen, <Duration?>[
        const Duration(seconds: 1),
        const Duration(seconds: 2),
      ]);
    });

    test(
      'completionStream and adhanCompleted fire only on completed',
      () async {
        final player = FakeAudioPlayer();
        final service = JustAudioPlaybackService(player);
        var completions = 0;
        var adhanCompletions = 0;
        final sub1 = service.completionStream().listen((_) => completions++);
        final sub2 = service.adhanCompleted.listen((_) => adhanCompletions++);
        addTearDown(sub1.cancel);
        addTearDown(sub2.cancel);

        player.processingController.add(ProcessingState.ready);
        player.processingController.add(ProcessingState.completed);
        player.processingController.add(ProcessingState.loading);
        player.processingController.add(ProcessingState.completed);
        await pumpEventQueue();

        expect(completions, 2);
        expect(adhanCompletions, 2);
      },
    );

    test('positionStream uses the 1 Hz position stream', () async {
      final player = FakeAudioPlayer();
      final service = JustAudioPlaybackService(player);

      final value = await service.positionStream().first;

      expect(value, const Duration(seconds: 3));
      expect(player.positionMinPeriod, const Duration(seconds: 1));
      expect(player.positionMaxPeriod, const Duration(seconds: 1));
    });
  });

  group('loadAndPlay', () {
    test(
      'file source loads by path with a tagged media item and plays',
      () async {
        final player = FakeAudioPlayer();
        final service = JustAudioPlaybackService(player);

        await service.loadAndPlay(
          const PlaybackSource.file(
            '/tmp/surah.mp3',
            mediaTitle: 'Al-Fatiha',
            artist: 'Mishary',
          ),
        );

        expect(player.filePath, '/tmp/surah.mp3');
        final tag = player.fileTag as MediaItem;
        final appName = platformLocalizations().appName;
        expect(tag.id, '/tmp/surah.mp3');
        expect(tag.title, '$appName \u2014 Al-Fatiha');
        expect(tag.artist, 'Mishary');
        expect(player.playCalls, 1);
      },
    );

    test('empty title and artist fall back to the app name and null', () async {
      final player = FakeAudioPlayer();
      final service = JustAudioPlaybackService(player);

      await service.loadAndPlay(const PlaybackSource.file('/tmp/x.mp3'));

      final tag = player.fileTag as MediaItem;
      expect(tag.title, platformLocalizations().appName);
      expect(tag.artist, isNull);
    });

    test(
      'url source loads by url string with the url as the item id',
      () async {
        final player = FakeAudioPlayer();
        final service = JustAudioPlaybackService(player);
        const u = 'https://cdn.example/z.mp3';

        await service.loadAndPlay(PlaybackSource.url(Uri.parse(u)));

        expect(player.url, u);
        expect((player.urlTag as MediaItem).id, u);
        expect(player.playCalls, 1);
      },
    );

    test('file source without a path is a StateError', () async {
      final service = JustAudioPlaybackService(FakeAudioPlayer());
      await expectLater(
        service.loadAndPlay(const PlaybackSource.file(null)),
        throwsStateError,
      );
    });

    test('url source without a uri is a StateError', () async {
      final service = JustAudioPlaybackService(FakeAudioPlayer());
      await expectLater(
        service.loadAndPlay(const PlaybackSource.url(null)),
        throwsStateError,
      );
    });
  });

  group('transport delegation', () {
    test(
      'pause, seek, speed, loop mode, resume, stop and dispose delegate',
      () async {
        final player = FakeAudioPlayer();
        final service = JustAudioPlaybackService(player);

        await service.pause();
        await service.seek(const Duration(minutes: 2));
        await service.setSpeed(1.5);
        await service.setLoopMode(true);
        await service.resume();
        await service.setLoopMode(false);
        await service.stop();
        await service.dispose();

        expect(player.pauseCalls, 1);
        expect(player.seekPosition, const Duration(minutes: 2));
        expect(player.recordedSpeed, 1.5);
        expect(player.recordedLoopMode, LoopMode.off);
        expect(player.playCalls, 1);
        expect(player.stopCalls, 1);
        expect(player.disposeCalls, 1);
      },
    );

    test('setLoopMode(true) maps to LoopMode.one', () async {
      final player = FakeAudioPlayer();
      final service = JustAudioPlaybackService(player);

      await service.setLoopMode(true);

      expect(player.recordedLoopMode, LoopMode.one);
    });
  });

  group('stopForAdhan', () {
    test('stops the player on the success path', () async {
      final player = FakeAudioPlayer();
      final service = JustAudioPlaybackService(player);

      await service.stopForAdhan();

      expect(player.stopCalls, 1);
    });

    test(
      'a failing stop is swallowed, never thrown into the adhan path',
      () async {
        final player = FakeAudioPlayer()..stopError = StateError('gone');
        final service = JustAudioPlaybackService(player);

        await service.stopForAdhan();

        expect(player.stopCalls, 1);
      },
    );
  });

  group('playAdhan', () {
    test('loads the bundled asset with a mandatory tag and plays', () async {
      final player = FakeAudioPlayer();
      final service = JustAudioPlaybackService(player);

      await service.playAdhan(
        'assets/audio/adhan.wav',
        id: 'adhan-1',
        title: 'Fajr adhan',
      );

      expect(player.recordedAudioSource, isNotNull);
      final tag =
          (player.recordedAudioSource! as IndexedAudioSource).tag as MediaItem;
      expect(tag.id, 'adhan-1');
      expect(tag.title, 'Fajr adhan');
      expect(player.playCalls, 1);
    });
  });

  group('issuePlayRequest', () {
    test('a failed play request is reported to the injected logger', () async {
      final logged = <String>[];
      final boom = StateError('no player');

      issuePlayRequest(
        () async => throw boom,
        operation: 'playback play request failed',
        log: (message, error, _) => logged.add('$message|${error.runtimeType}'),
      );
      await pumpEventQueue();

      expect(logged, <String>['playback play request failed|StateError']);
    });

    test(
      'a failed play request without a logger uses the default log',
      () async {
        issuePlayRequest(
          () async => throw StateError('no player'),
          operation: 'playback play request failed',
        );
        await pumpEventQueue();
      },
    );

    test('a successful play request logs nothing', () async {
      final logged = <String>[];

      issuePlayRequest(
        () async {},
        operation: 'unused',
        log: (message, _, _) => logged.add(message),
      );
      await pumpEventQueue();

      expect(logged, isEmpty);
    });
  });
}

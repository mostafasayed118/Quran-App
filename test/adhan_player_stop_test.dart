import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/domain/adhan_player.dart';
import 'package:quran_yahdi/core/domain/media_playback_control.dart';
import 'package:quran_yahdi/features/notifications/data/just_audio_adhan_player.dart';

class _FakeControl implements MediaPlaybackControl {
  final completions = StreamController<void>.broadcast();
  int stopCalls = 0;

  @override
  Future<void> stopForAdhan() async => stopCalls++;

  @override
  Future<void> playAdhan(
    String assetPath, {
    required String id,
    required String title,
  }) async {}

  @override
  Stream<void> get adhanCompleted => completions.stream;
}

void main() {
  test('stop silences the control and returns the player to idle', () async {
    final control = _FakeControl();
    addTearDown(control.completions.close);
    final player = JustAudioAdhanPlayer(
      ready: () async => true,
      control: control,
    );
    addTearDown(player.dispose);

    await player.play('madinah_ejaz215_x125');
    expect(player.stateNow.status, AdhanPlaybackStatus.playing);

    await player.stop();
    expect(control.stopCalls, greaterThanOrEqualTo(2));
    expect(player.stateNow.status, AdhanPlaybackStatus.idle);
  });

  test('a natural completion event returns the player to idle', () async {
    final control = _FakeControl();
    addTearDown(control.completions.close);
    final player = JustAudioAdhanPlayer(
      ready: () async => true,
      control: control,
    );
    addTearDown(player.dispose);

    await player.play('madinah_ejaz215_x125');
    expect(player.stateNow.status, AdhanPlaybackStatus.playing);

    control.completions.add(null);
    await pumpEventQueue();
    expect(player.stateNow.status, AdhanPlaybackStatus.idle);
  });

  test('dispose closes the state stream', () async {
    final control = _FakeControl();
    addTearDown(control.completions.close);
    final player = JustAudioAdhanPlayer(
      ready: () async => true,
      control: control,
    );

    final done = Completer<void>();
    final sub = player.state.listen(
      (_) {},
      onDone: () {
        if (!done.isCompleted) done.complete();
      },
    );
    addTearDown(sub.cancel);

    await player.dispose();
    await done.future.timeout(const Duration(seconds: 2));
    expect(control.stopCalls, 1);
  });
}

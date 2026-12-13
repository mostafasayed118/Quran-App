import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/domain/adhan_catalog.dart';
import 'package:quran_yahdi/core/domain/adhan_player.dart';
import 'package:quran_yahdi/core/domain/adhan_preferences.dart';
import 'package:quran_yahdi/features/settings/presentation/adhan_picker_cubit.dart';
import 'package:quran_yahdi/features/settings/presentation/adhan_picker_state.dart';

class _Prefs implements AdhanPreferences {
  _Prefs({String? adhanId, String? fajrId})
    : _id = adhanId ?? kDefaultAdhanId,
      _fajr = fajrId;

  String _id;
  String? _fajr;
  bool failLoad = false;
  bool failWrite = false;

  @override
  Future<String> adhanId() async {
    if (failLoad) throw StateError('read failed');
    return _id;
  }

  @override
  Future<String?> fajrAdhanId() async => _fajr;

  @override
  Future<void> setAdhanId(String id) async {
    if (failWrite) throw StateError('write failed');
    _id = id;
  }

  @override
  Future<void> setFajrAdhanId(String? id) async {
    if (failWrite) throw StateError('write failed');
    _fajr = id;
  }
}

class _Player implements AdhanPlayer {
  final controller = StreamController<AdhanPlaybackState>.broadcast();
  bool failPreview = false;
  bool failStop = false;
  int stopCalls = 0;

  @override
  Stream<AdhanPlaybackState> get state => controller.stream;

  @override
  Future<void> play(String trackId) async {}

  @override
  Future<void> preview(String trackId) async {
    if (failPreview) throw StateError('preview failed');
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    if (failStop) throw StateError('stop failed');
  }

  Future<void> dispose() => controller.close();
}

void main() {
  late _Prefs prefs;
  late _Player player;
  late int reschedules;
  late AdhanPickerCubit cubit;

  Future<void> build({bool start = true, bool rescheduleFails = false}) async {
    prefs = _Prefs();
    player = _Player();
    reschedules = 0;
    cubit = AdhanPickerCubit(
      prefs: prefs,
      player: player,
      reschedule: () async {
        reschedules++;
        if (rescheduleFails) throw StateError('replan failed');
      },
    );
    addTearDown(cubit.close);
    addTearDown(player.dispose);
    if (start) await cubit.start();
  }

  AdhanPickerReady ready() => cubit.state as AdhanPickerReady;

  test('a failed initial load emits the failed state', () async {
    await build(start: false);
    prefs.failLoad = true;

    await cubit.start();

    expect(cubit.state, isA<AdhanPickerFailed>());
  });

  test('a failed global write keeps the old choice and skips replan', () async {
    await build();
    final before = ready().adhanId;
    prefs.failWrite = true;

    await cubit.select('other-track');

    expect(ready().adhanId, before);
    expect(reschedules, 0);
  });

  test('a failed Fajr write keeps the old override and skips replan', () async {
    await build();
    prefs.failWrite = true;

    await cubit.selectFajr('fajr-track');

    expect(ready().fajrAdhanId, isNull);
    expect(reschedules, 0);
  });

  test('a failed preview start clears the previewing flag', () async {
    await build();
    player.failPreview = true;

    await cubit.preview('some-track');

    expect(ready().previewingId, isNull);
  });

  test('a failed stop still clears the previewing flag', () async {
    await build();
    await cubit.preview('some-track');
    expect(ready().previewingId, 'some-track');

    player.failStop = true;
    await cubit.stopPreview();

    expect(ready().previewingId, isNull);
    expect(player.stopCalls, 1);
  });

  test('a failed replan keeps the persisted choice on screen', () async {
    await build(rescheduleFails: true);

    await cubit.select('chosen-track');

    expect(ready().adhanId, 'chosen-track');
    expect(reschedules, 1);
  });

  test('player idle completion clears a running preview flag', () async {
    await build();
    await cubit.preview('some-track');
    expect(ready().previewingId, 'some-track');

    player.controller.add(AdhanPlaybackState.idle);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(ready().previewingId, isNull);
  });

  test('player non-idle snapshots leave the preview flag alone', () async {
    await build();
    await cubit.preview('some-track');

    player.controller.add(
      const AdhanPlaybackState(status: AdhanPlaybackStatus.playing),
    );
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(ready().previewingId, 'some-track');
  });

  test('mutations before start are ignored without writes', () async {
    await build(start: false);

    await cubit.select('chosen-track');
    await cubit.selectFajr('chosen-fajr');
    await cubit.preview('some-track');

    expect(cubit.state, isA<AdhanPickerLoading>());
    expect(reschedules, 0);
  });

  test('fast consecutive selects land in tap order', () async {
    await build();

    final first = cubit.select('track-a');
    final second = cubit.select('track-b');
    await Future.wait([first, second]);

    expect(ready().adhanId, 'track-b');
    expect(reschedules, 2);
  });
}

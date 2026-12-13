import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/domain/adhan_catalog.dart';
import 'package:quran_yahdi/core/domain/adhan_player.dart';
import 'package:quran_yahdi/core/domain/adhan_preferences.dart';
import 'package:quran_yahdi/features/settings/presentation/adhan_picker_cubit.dart';
import 'package:quran_yahdi/features/settings/presentation/adhan_picker_screen.dart';
import 'package:quran_yahdi/features/settings/presentation/adhan_picker_state.dart';

import 'support/host.dart';

class _FakePrefs implements AdhanPreferences {
  @override
  Future<String> adhanId() async => kAdhanCatalog.first.id;

  @override
  Future<String?> fajrAdhanId() async => null;

  @override
  Future<void> setAdhanId(String id) async {}

  @override
  Future<void> setFajrAdhanId(String? id) async {}
}

class _FakePlayer implements AdhanPlayer {
  final states = StreamController<AdhanPlaybackState>.broadcast();

  @override
  Stream<AdhanPlaybackState> get state => states.stream;

  @override
  Future<void> play(String trackId) async {}

  @override
  Future<void> preview(String trackId) async {
    states.add(
      AdhanPlaybackState(status: AdhanPlaybackStatus.playing, trackId: trackId),
    );
  }

  @override
  Future<void> stop() async =>
      states.add(const AdhanPlaybackState(status: AdhanPlaybackStatus.idle));
}

void main() {
  test('previewingId clears when the player goes idle on its own', () async {
    final player = _FakePlayer();
    final cubit = AdhanPickerCubit(
      prefs: _FakePrefs(),
      player: player,
      reschedule: () async {},
    );
    addTearDown(() async {
      await cubit.close();
      await player.states.close();
    });
    await cubit.start();
    final id = kAdhanCatalog.first.id;
    await cubit.preview(id);
    expect((cubit.state as AdhanPickerReady).previewingId, id);

    // Natural completion: the player emits idle without any stop() call.
    player.states.add(AdhanPlaybackState.idle);
    await pumpEventQueue();
    expect((cubit.state as AdhanPickerReady).previewingId, isNull);
  });

  testWidgets('picker rows put the locale name first in English', (
    tester,
  ) async {
    final cubit = AdhanPickerCubit(
      prefs: _FakePrefs(),
      player: _FakePlayer(),
      reschedule: () async {},
    );
    addTearDown(cubit.close);
    await cubit.start();

    await tester.pumpWidget(
      appShell(
        locale: const Locale('en'),
        home: const AdhanPickerScreen(),
        wrap: (app) =>
            BlocProvider<AdhanPickerCubit>.value(value: cubit, child: app),
      ),
    );
    await tester.pump();

    final track = kAdhanCatalog.first;
    // Title carries the English name; the Arabic name is the subtitle.
    // The track appears twice (global + Fajr sections).
    expect(find.widgetWithText(ListTile, track.nameEn), findsNWidgets(2));
    expect(find.widgetWithText(ListTile, track.nameAr), findsNWidgets(2));
    final tile = tester.widget<ListTile>(
      find.widgetWithText(ListTile, track.nameEn).first,
    );
    expect((tile.subtitle as Text).data, track.nameAr);
  });
}

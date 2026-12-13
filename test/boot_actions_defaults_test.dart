import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:quran_yahdi/app/boot_actions.dart';
import 'package:quran_yahdi/app/di/injector.dart';
import 'package:quran_yahdi/app/version_gate.dart';
import 'package:quran_yahdi/core/domain/adhan_player.dart';
import 'package:quran_yahdi/core/domain/version_ack_store.dart';
import 'package:quran_yahdi/core/domain/version_policy.dart';
import 'package:quran_yahdi/core/domain/version_policy_source.dart';

class _FakeAdhanPlayer implements AdhanPlayer {
  final played = <String>[];

  @override
  Future<void> play(String trackId) async => played.add(trackId);

  @override
  Future<void> preview(String trackId) async {}

  @override
  Future<void> stop() async {}

  @override
  Stream<AdhanPlaybackState> get state =>
      Stream<AdhanPlaybackState>.value(AdhanPlaybackState.idle);
}

class _StaticSource implements VersionPolicySource {
  _StaticSource(this.policy);

  final VersionPolicy? policy;

  @override
  Future<VersionPolicy?> fetch() async => policy;
}

class _MemoryAckStore implements VersionAckStore {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String latest) async {}
}

const _recommendedPolicy = VersionPolicy(
  minSupported: AppVersion(1, 0, 0),
  latest: AppVersion(1, 0, 1),
);

void main() {
  setUp(() async {
    await getIt.reset();
  });

  group('default seams fail open without plugins or registrations', () {
    test('background reminder registration completes on a bare host', () async {
      await registerBackgroundReminders();
    });

    test('catalog warm-up completes with nothing registered', () async {
      await warmReciterCatalog();
    });

    test('reminder launch routing completes with no binding', () async {
      await openReminderLaunchTarget();
    });

    test('adhan launch routing completes with no binding', () async {
      await playAdhanLaunchTarget();
    });

    test('the default adhan play path uses the registered player', () async {
      final player = _FakeAdhanPlayer();
      getIt.registerSingleton<AdhanPlayer>(player);

      await playAdhanLaunchTarget(launchAdhanActionId: () async => 'track-1');

      expect(player.played, <String>['track-1']);
    });

    test('boot notification grace completes with nothing registered', () async {
      await requestBootNotificationGrace();
    });

    test(
      'boot grace with a stored choice still fails open on the default path',
      () async {
        await requestBootNotificationGrace(azkarEnabled: () async => true);
      },
    );

    test('deep-link listening defaults to the app router tear-off', () {
      expect(
        () => listenForDeepLinks(linkStream: () => const Stream<Uri>.empty()),
        returnsNormally,
      );
    });
  });

  group('attachVersionGate resolves gate, source and ack from getIt', () {
    test('a missing gate fails open and pushes nothing', () async {
      var pushes = 0;

      await attachVersionGate(
        loadInstalled: () async => const AppVersion(1, 0, 0),
        pushUpdate: () async => pushes++,
      );

      expect(pushes, 0);
    });

    test('a missing source leaves the registered gate untouched', () async {
      final gate = VersionGate();
      getIt.registerSingleton<VersionGate>(gate);
      var pushes = 0;

      await attachVersionGate(
        loadInstalled: () async => const AppVersion(1, 0, 0),
        pushUpdate: () async => pushes++,
      );

      expect(gate.verdict, isNull);
      expect(pushes, 0);
    });

    test('a missing ack store leaves the gate unattached', () async {
      final gate = VersionGate();
      getIt
        ..registerSingleton<VersionGate>(gate)
        ..registerSingleton<VersionPolicySource>(
          _StaticSource(_recommendedPolicy),
        );
      var pushes = 0;

      await attachVersionGate(
        loadInstalled: () async => const AppVersion(1, 0, 0),
        pushUpdate: () async => pushes++,
      );

      expect(gate.verdict, isNull);
      expect(pushes, 0);
    });

    test('fully registered defaults attach and push the prompt', () async {
      final gate = VersionGate();
      getIt
        ..registerSingleton<VersionGate>(gate)
        ..registerSingleton<VersionPolicySource>(
          _StaticSource(_recommendedPolicy),
        )
        ..registerSingleton<VersionAckStore>(_MemoryAckStore());
      var pushes = 0;

      await attachVersionGate(
        loadInstalled: () async => const AppVersion(1, 0, 0),
        pushUpdate: () async => pushes++,
      );

      expect(gate.verdict, VersionVerdict.updateRecommended);
      expect(pushes, 1);
    });
  });

  group('the default installed-version loader', () {
    test('reads version plus build from package info', () async {
      final gate = VersionGate();

      PackageInfo.setMockInitialValues(
        appName: 'Quran Yahdi',
        packageName: 'com.example.quran_yahdi',
        version: '1.0.0',
        buildNumber: '7',
        buildSignature: 'test',
      );
      await attachVersionGate(
        gate: gate,
        source: _StaticSource(_recommendedPolicy),
        ackStore: _MemoryAckStore(),
        pushUpdate: () async {},
      );

      expect(gate.verdict, VersionVerdict.updateRecommended);
    });

    test(
      'falls back to the bare version when the build suffix is odd',
      () async {
        final gate = VersionGate();
        PackageInfo.setMockInitialValues(
          appName: 'Quran Yahdi',
          packageName: 'com.example.quran_yahdi',
          version: '1.0.0',
          buildNumber: '',
          buildSignature: 'test',
        );

        await attachVersionGate(
          gate: gate,
          source: _StaticSource(_recommendedPolicy),
          ackStore: _MemoryAckStore(),
          pushUpdate: () async {},
        );

        expect(gate.verdict, VersionVerdict.updateRecommended);
      },
    );
  });
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/app/boot_actions.dart';
import 'package:quran_yahdi/app/version_gate.dart';
import 'package:quran_yahdi/core/domain/version_ack_store.dart';
import 'package:quran_yahdi/core/domain/version_policy.dart';
import 'package:quran_yahdi/core/domain/version_policy_source.dart';
import 'package:quran_yahdi/core/utils/app_routes.dart';
import 'package:quran_yahdi/features/notifications/data/reminder_planner.dart'
    show azkarReminderPayload, prayerReminderPayload, wirdReminderPayload;

class _StaticSource implements VersionPolicySource {
  _StaticSource(this.policy);

  final VersionPolicy? policy;
  Object? error;

  @override
  Future<VersionPolicy?> fetch() async {
    if (error != null) throw error!;
    return policy;
  }
}

class _MemoryAckStore implements VersionAckStore {
  String? value;
  Object? readError;
  Object? writeError;

  @override
  Future<String?> read() async {
    if (readError != null) throw readError!;
    return value;
  }

  @override
  Future<void> write(String latest) async {
    if (writeError != null) throw writeError!;
    value = latest;
  }
}

const _recommendedPolicy = VersionPolicy(
  minSupported: AppVersion(1, 0, 0),
  latest: AppVersion(1, 0, 1),
);

void main() {
  group('registerBackgroundReminders', () {
    test('delegates to the registrar exactly once', () async {
      var calls = 0;
      await registerBackgroundReminders(register: () async => calls++);
      expect(calls, 1);
    });

    test('a registrar failure is swallowed, never thrown into boot', () async {
      await registerBackgroundReminders(
        register: () async => throw StateError('no workmanager'),
      );
    });
  });

  group('warmReciterCatalog', () {
    test('delegates to the warmer exactly once', () async {
      var calls = 0;
      await warmReciterCatalog(warm: () async => calls++);
      expect(calls, 1);
    });

    test('a warmer failure is swallowed, offline stays offline', () async {
      await warmReciterCatalog(warm: () async => throw StateError('offline'));
    });
  });

  group('openReminderLaunchTarget', () {
    test('a prayer payload navigates to the prayer times route', () async {
      final navigated = <String>[];
      await openReminderLaunchTarget(
        launchPayload: () async => prayerReminderPayload,
        navigate: navigated.add,
      );
      expect(navigated, <String>[AppRoutes.prayerTimes]);
    });

    test('an azkar payload navigates to the azkar route', () async {
      final navigated = <String>[];
      await openReminderLaunchTarget(
        launchPayload: () async => azkarReminderPayload,
        navigate: navigated.add,
      );
      expect(navigated, <String>[AppRoutes.azkar]);
    });

    test('a wird payload navigates to the worship route', () async {
      final navigated = <String>[];
      await openReminderLaunchTarget(
        launchPayload: () async => wirdReminderPayload,
        navigate: navigated.add,
      );
      expect(navigated, <String>[AppRoutes.worship]);
    });

    test('an unknown or absent payload navigates nowhere', () async {
      final navigated = <String>[];
      await openReminderLaunchTarget(
        launchPayload: () async => 'unknown',
        navigate: navigated.add,
      );
      await openReminderLaunchTarget(
        launchPayload: () async => null,
        navigate: navigated.add,
      );
      expect(navigated, isEmpty);
    });

    test('a launch-details failure never breaks boot', () async {
      final navigated = <String>[];
      await openReminderLaunchTarget(
        launchPayload: () async => throw StateError('no plugin'),
        navigate: navigated.add,
      );
      expect(navigated, isEmpty);
    });
  });

  group('playAdhanLaunchTarget', () {
    test('a cold adhan action plays its track', () async {
      final played = <String>[];
      await playAdhanLaunchTarget(
        launchAdhanActionId: () async => 'fajr',
        playAdhan: (trackId) async => played.add(trackId),
      );
      expect(played, <String>['fajr']);
    });

    test('no cold adhan action plays nothing', () async {
      final played = <String>[];
      await playAdhanLaunchTarget(
        launchAdhanActionId: () async => null,
        playAdhan: (trackId) async => played.add(trackId),
      );
      expect(played, isEmpty);
    });

    test('a launch-details failure never breaks boot', () async {
      await playAdhanLaunchTarget(
        launchAdhanActionId: () async => throw StateError('no plugin'),
        playAdhan: (_) async {},
      );
    });

    test('a player failure never breaks boot', () async {
      await playAdhanLaunchTarget(
        launchAdhanActionId: () async => 'fajr',
        playAdhan: (_) async => throw StateError('no audio'),
      );
    });
  });

  group('requestBootNotificationGrace', () {
    test('the stored azkar choice is handed to the grace request', () async {
      final requested = <bool>[];
      await requestBootNotificationGrace(
        azkarEnabled: () async => true,
        requestPermission: (v) async => requested.add(v),
      );
      await requestBootNotificationGrace(
        azkarEnabled: () async => false,
        requestPermission: (v) async => requested.add(v),
      );
      expect(requested, <bool>[true, false]);
    });

    test('a settings failure never breaks boot and asks nothing', () async {
      var asked = 0;
      await requestBootNotificationGrace(
        azkarEnabled: () async => throw StateError('db gone'),
        requestPermission: (_) async => asked++,
      );
      expect(asked, 0);
    });

    test('a permission failure never breaks boot', () async {
      await requestBootNotificationGrace(
        azkarEnabled: () async => true,
        requestPermission: (_) async => throw StateError('no plugin'),
      );
    });
  });

  group('openDeepLinkLaunchTarget', () {
    test('a claimed content link navigates to its route', () async {
      final navigated = <String>[];
      await openDeepLinkLaunchTarget(
        initialLink: () async =>
            Uri.parse('https://quranyahdi.pages.dev/quran'),
        navigate: navigated.add,
      );
      expect(navigated, <String>[AppRoutes.quran]);
    });

    test('no cold link, or an unclaimed one, navigates nowhere', () async {
      final navigated = <String>[];
      await openDeepLinkLaunchTarget(
        initialLink: () async => null,
        navigate: navigated.add,
      );
      await openDeepLinkLaunchTarget(
        initialLink: () async => Uri.parse('https://example.com/quran'),
        navigate: navigated.add,
      );
      expect(navigated, isEmpty);
    });

    test('a link-read failure never breaks boot', () async {
      final navigated = <String>[];
      await openDeepLinkLaunchTarget(
        initialLink: () async => throw StateError('no plugin'),
        navigate: navigated.add,
      );
      expect(navigated, isEmpty);
    });
  });

  group('listenForDeepLinks', () {
    test('warm links navigate through the same mapping', () async {
      final controller = StreamController<Uri>();
      addTearDown(controller.close);
      final navigated = <String>[];

      listenForDeepLinks(
        linkStream: () => controller.stream,
        navigate: navigated.add,
      );
      controller.add(Uri.parse('https://quranyahdi.pages.dev/reciters'));
      controller.add(Uri.parse('https://example.com/reciters'));
      await pumpEventQueue();

      expect(navigated, <String>[AppRoutes.recitation]);
    });
  });

  group('attachVersionGate', () {
    Future<void> attach({
      required VersionGate gate,
      required _StaticSource source,
      required _MemoryAckStore ackStore,
      AppVersion? installed = const AppVersion(1, 0, 0),
      required void Function() onPush,
    }) => attachVersionGate(
      loadInstalled: () async => installed,
      gate: gate,
      source: source,
      ackStore: ackStore,
      pushUpdate: () async => onPush(),
    );

    test(
      'a recommended update not yet acked pushes the update route',
      () async {
        final gate = VersionGate();
        var pushes = 0;

        await attach(
          gate: gate,
          source: _StaticSource(_recommendedPolicy),
          ackStore: _MemoryAckStore(),
          onPush: () => pushes++,
        );

        expect(gate.verdict, VersionVerdict.updateRecommended);
        expect(pushes, 1);
      },
    );

    test('an acked recommendation does not push again', () async {
      final gate = VersionGate();
      var pushes = 0;

      await attach(
        gate: gate,
        source: _StaticSource(_recommendedPolicy),
        ackStore: _MemoryAckStore()..value = '1.0.1',
        onPush: () => pushes++,
      );

      expect(gate.shouldShowRecommendedPrompt, isFalse);
      expect(pushes, 0);
    });

    test('an up-to-date install never pushes', () async {
      final gate = VersionGate();
      var pushes = 0;

      await attach(
        gate: gate,
        source: _StaticSource(_recommendedPolicy),
        ackStore: _MemoryAckStore(),
        installed: const AppVersion(1, 0, 1),
        onPush: () => pushes++,
      );

      expect(gate.verdict, VersionVerdict.upToDate);
      expect(pushes, 0);
    });

    test(
      'a mandatory policy never pushes from here, the router owns it',
      () async {
        final gate = VersionGate();
        var pushes = 0;

        await attach(
          gate: gate,
          source: _StaticSource(_recommendedPolicy),
          ackStore: _MemoryAckStore(),
          installed: const AppVersion(0, 9, 0),
          onPush: () => pushes++,
        );

        expect(gate.verdict, VersionVerdict.updateRequired);
        expect(gate.decide(AppRoutes.home), AppRoutes.update);
        expect(pushes, 0);
      },
    );

    test('an unreadable installed version falls back to 1.0.0', () async {
      final gate = VersionGate();
      var pushes = 0;

      await attach(
        gate: gate,
        source: _StaticSource(_recommendedPolicy),
        ackStore: _MemoryAckStore(),
        installed: null,
        onPush: () => pushes++,
      );

      expect(gate.verdict, VersionVerdict.updateRecommended);
      expect(pushes, 1);
    });

    test('a version-read failure leaves the gate untouched', () async {
      final gate = VersionGate();
      var pushes = 0;

      await attachVersionGate(
        loadInstalled: () async => throw StateError('no package info'),
        gate: gate,
        source: _StaticSource(_recommendedPolicy),
        ackStore: _MemoryAckStore(),
        pushUpdate: () async => pushes++,
      );

      expect(gate.verdict, isNull);
      expect(pushes, 0);
    });

    test('an ack-read failure still lands the verdict and the push', () async {
      final gate = VersionGate();
      var pushes = 0;

      await attach(
        gate: gate,
        source: _StaticSource(_recommendedPolicy),
        ackStore: _MemoryAckStore()..readError = StateError('db gone'),
        onPush: () => pushes++,
      );

      expect(gate.verdict, VersionVerdict.updateRecommended);
      expect(pushes, 1);
    });

    test(
      'a policy-fetch failure fails open with no verdict and no push',
      () async {
        final gate = VersionGate();
        var pushes = 0;

        await attach(
          gate: gate,
          source: _StaticSource(null)..error = StateError('offline'),
          ackStore: _MemoryAckStore(),
          onPush: () => pushes++,
        );

        expect(gate.verdict, isNull);
        expect(pushes, 0);
      },
    );

    test('a failing ack write still acks in memory', () async {
      final gate = VersionGate();
      final ackStore = _MemoryAckStore();
      gate.attach(
        source: _StaticSource(_recommendedPolicy),
        ackStore: ackStore,
        installed: const AppVersion(1, 0, 0),
      );
      await gate.settled;
      expect(gate.shouldShowRecommendedPrompt, isTrue);

      ackStore.writeError = StateError('db gone');
      await gate.acknowledgeRecommended();

      expect(gate.shouldShowRecommendedPrompt, isFalse);
    });
  });
}

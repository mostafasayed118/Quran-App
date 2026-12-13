import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:quran_yahdi/core/utils/app_log.dart';
import 'package:workmanager/workmanager.dart';

import '../core/domain/adhan_player.dart';
import '../core/domain/version_ack_store.dart';
import '../core/domain/version_policy.dart';
import '../core/domain/version_policy_source.dart';
import '../core/utils/app_routes.dart';
import '../core/utils/deep_links.dart';
import '../features/notifications/data/notifications_binding.dart';
import '../features/notifications/data/reminder_planner.dart'
    show azkarReminderPayload, prayerReminderPayload, wirdReminderPayload;
import '../features/notifications/data/reminder_settings.dart';
import '../features/recitation/data/reciter_repository.dart';
import 'di/injector.dart';
import 'reminder_background_task.dart';
import 'router.dart';
import 'version_gate.dart';

/// Boot side effects that run behind the first frame. Split out of
/// `main.dart` with injectable seams (each parameter defaults to the exact
/// production wiring `main` used inline) so the fail-open contracts are
/// testable without plugins; behavior is unchanged.

/// Registers the periodic background re-plan (WorkManager).
///
/// Behind the first frame and best-effort: a platform without WorkManager, a
/// test host or a refused registration must never affect boot. The schedule
/// is already applied by the boot reminder schedule; this keeps the rolling
/// window fresh (and recovers the alarms right after a long boot) while the
/// app stays closed. Registration is idempotent: the platform keeps the
/// existing task.
Future<void> registerBackgroundReminders({
  Future<void> Function()? register,
}) async {
  try {
    if (register != null) {
      await register();
    } else {
      await Workmanager().initialize(reminderTaskDispatcher);
      await Workmanager().registerPeriodicTask(
        reminderRefreshUniqueName,
        reminderRefreshTask,
        frequency: reminderRefreshFrequency,
        // The first run lands right after the task is first registered, so
        // the background path proves itself on a fresh install instead of
        // waiting a full period, and a device check does not have to sit
        // for 30 minutes.
        initialDelay: const Duration(seconds: 15),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    }
  } on Object catch (error, stackTrace) {
    appLog(
      'background reminder registration failed',
      name: 'quran_yahdi/boot',
      error: error.runtimeType,
      stackTrace: stackTrace,
    );
  }
}

/// First-run warm-up for the audio catalog.
///
/// The reader's play button resolves a reciter from the DB, which is empty
/// until the mp3quran catalog has been fetched once. Fetching here (behind
/// the first frame, never on the boot path) makes playback work before the
/// user ever opens the recitations screen. Fail-open: offline stays
/// offline, and the recitations screen keeps its own retry path.
Future<void> warmReciterCatalog({Future<void> Function()? warm}) async {
  try {
    if (warm != null) {
      await warm();
    } else {
      await getIt<ReciterRepository>().ensureCatalog();
    }
  } on Object catch (error, stackTrace) {
    appLog(
      'reciter catalog warm-up failed',
      name: 'quran_yahdi/boot',
      error: error.runtimeType,
      stackTrace: stackTrace,
    );
  }
}

/// Tap-target route for a reminder payload; null for unknown/absent
/// payloads (the caller falls back to `/home`). Warm taps and cold
/// launches share it.
String? reminderRouteFor(String? payload) => switch (payload) {
  prayerReminderPayload => AppRoutes.prayerTimes,
  azkarReminderPayload => AppRoutes.azkar,
  wirdReminderPayload => AppRoutes.worship,
  _ => null,
};

void _navigateAfterFrame(String route) {
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => AppRouter.router.go(route),
  );
}

/// Cold-start routing: when the app was launched by tapping a reminder,
/// land on its own screen instead of home. Best-effort: a launch-details
/// read failure never breaks boot.
Future<void> openReminderLaunchTarget({
  Future<String?> Function()? launchPayload,
  void Function(String route)? navigate,
}) async {
  final go = navigate ?? _navigateAfterFrame;
  try {
    final payload =
        await (launchPayload?.call() ??
            getIt<NotificationsBinding>().launchPayload());
    final route = reminderRouteFor(payload);
    if (route == null) return;
    go(route);
  } on Object catch (error, stackTrace) {
    appLog(
      'reminder launch routing failed',
      name: 'quran_yahdi/boot',
      error: error.runtimeType,
      stackTrace: stackTrace,
    );
  }
}

/// Cold-start "play adhan" action: the app was launched by the
/// notification's action button, so start the adhan once the plugins are
/// up. Best-effort: a failure never breaks boot.
Future<void> playAdhanLaunchTarget({
  Future<String?> Function()? launchAdhanActionId,
  Future<void> Function(String trackId)? playAdhan,
}) async {
  try {
    final trackId =
        await (launchAdhanActionId?.call() ??
            getIt<NotificationsBinding>().launchAdhanActionId());
    if (trackId == null) return;
    if (playAdhan != null) {
      await playAdhan(trackId);
    } else {
      await getIt<AdhanPlayer>().play(trackId);
    }
  } on Object catch (error, stackTrace) {
    appLog(
      'adhan launch target failed',
      name: 'quran_yahdi/boot',
      error: error.runtimeType,
      stackTrace: stackTrace,
    );
  }
}

/// First-boot POST_NOTIFICATIONS grace: run once after plugin init, only
/// for an azkar-reminders opt-in user with notifications off at the OS
/// level. Best-effort: a DB or plugin failure never breaks boot.
Future<void> requestBootNotificationGrace({
  Future<bool> Function()? azkarEnabled,
  Future<void> Function(bool azkarEnabled)? requestPermission,
}) async {
  try {
    final enabled =
        await (azkarEnabled?.call() ??
            getIt<ReminderSettings>().azkarEnabled());
    if (requestPermission != null) {
      await requestPermission(enabled);
    } else {
      await getIt<NotificationsBinding>().requestBootPermission(
        azkarEnabled: enabled,
      );
    }
  } on Object catch (error, stackTrace) {
    appLog(
      'boot notification grace failed',
      name: 'quran_yahdi/boot',
      error: error.runtimeType,
      stackTrace: stackTrace,
    );
  }
}

/// Cold-start deep-link routing: when the app was launched from a claimed
/// content link, land on its mapped route. Best-effort: a link read
/// failure never breaks boot.
Future<void> openDeepLinkLaunchTarget({
  Future<Uri?> Function()? initialLink,
  void Function(String route)? navigate,
}) async {
  final go = navigate ?? _navigateAfterFrame;
  try {
    final uri = await (initialLink?.call() ?? AppLinks().getInitialLink());
    if (uri == null) return;
    final route = deepLinkRouteFor(uri);
    if (route == null) return;
    go(route);
  } on Object catch (error, stackTrace) {
    appLog(
      'deep link launch routing failed',
      name: 'quran_yahdi/boot',
      error: error.runtimeType,
      stackTrace: stackTrace,
    );
  }
}

Future<AppVersion?> _loadInstalledVersion() async {
  final info = await PackageInfo.fromPlatform();
  return AppVersion.parse('${info.version}+${info.buildNumber}') ??
      AppVersion.parse(info.version);
}

Future<void> _pushRecommendedUpdate() async {
  await WidgetsBinding.instance.endOfFrame;
  await AppRouter.router.push(AppRoutes.update);
}

/// Resolves the installed version and attaches the version gate.
///
/// When (and only when) the policy read reports "update recommended" (the
/// install is supported but behind the latest) and the user has not
/// already dismissed this recommendation, the optional-update prompt is
/// pushed once after the first frame settles. A mandatory policy never
/// pushes: the router redirects everything to `/update` on its own.
Future<void> attachVersionGate({
  Future<AppVersion?> Function()? loadInstalled,
  VersionGate? gate,
  VersionPolicySource? source,
  VersionAckStore? ackStore,
  Future<void> Function()? pushUpdate,
}) async {
  try {
    final load = loadInstalled ?? _loadInstalledVersion;
    final resolvedGate = gate ?? getIt<VersionGate>();
    final installed = await load() ?? const AppVersion(1, 0, 0);
    resolvedGate.attach(
      source: source ?? getIt<VersionPolicySource>(),
      ackStore: ackStore ?? getIt<VersionAckStore>(),
      installed: installed,
    );
    await resolvedGate.settled;
    if (!resolvedGate.shouldShowRecommendedPrompt) return;
    await (pushUpdate ?? _pushRecommendedUpdate)();
  } on Object catch (error, stackTrace) {
    appLog(
      'version gate attach failed',
      name: 'quran_yahdi/version-gate',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

/// Warm deep links: every link that arrives while the app runs maps
/// through the pure [deepLinkRouteFor] and navigates. Disclosed v1: the
/// app-lifetime listener is never disposed, and on platforms that replay
/// the initial link on the stream the second navigation to the same route
/// is idempotent.
void listenForDeepLinks({
  Stream<Uri> Function()? linkStream,
  void Function(String route)? navigate,
}) {
  final go = navigate ?? AppRouter.router.go;
  final stream = linkStream?.call() ?? AppLinks().uriLinkStream;
  stream.listen((uri) {
    final route = deepLinkRouteFor(uri);
    if (route != null) go(route);
  });
}

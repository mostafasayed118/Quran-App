import 'dart:async';

import 'package:just_audio_background/just_audio_background.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/boot_actions.dart';
import 'app/bootstrap.dart';
import 'app/di/injector.dart';
import 'app/onboarding_gate.dart';
import 'app/router.dart';
import 'core/domain/adhan_player.dart';
import 'core/l10n/app_locale_controller.dart';
import 'core/l10n/platform_localizations.dart';
import 'core/theme/app_theme_controller.dart';
import 'core/theme/prayer_skin_controller.dart';
import 'core/utils/app_routes.dart';
import 'core/utils/boot_fail_open.dart';
import 'features/notifications/data/notifications_binding.dart';
import 'features/recitation/playback/background_init_guard.dart';

export 'app/boot_actions.dart' show reminderRouteFor;

/// F-D1 fail-open budgets: the two plugin inits may each take at most this
/// long — a plugin that overruns is abandoned and boot proceeds (the helper
/// logs the failure under `quran_yahdi/boot`).
///
/// The inits run BEHIND the first frame, so these are a backstop on a stuck
/// plugin, not the time the user spends on a blank splash.
const _bootAudioInitTimeout = Duration(milliseconds: 1500);
const _bootNotificationsInitTimeout = Duration(milliseconds: 1500);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies(
    audioRootResolver: defaultAudioRootResolver,
    citiesLoader: defaultCitiesLoader,
    azkarLoader: defaultAzkarLoader,
    duasLoader: defaultDuasLoader,
    ruqyahLoader: defaultRuqyahLoader,
    asmaLoader: defaultAsmaLoader,
    libraryCatalogLoader: defaultLibraryCatalogLoader,
    libraryRootResolver: defaultLibraryRootResolver,
  );
  final loc = platformLocalizations();
  // Arm the first-run gate: constructing it attaches the persisted flag and
  // kicks the first read. The router consults the cache synchronously and
  // re-runs its redirect when the read lands, so the flow opens as soon as the
  // answer is known — and a launch target (reminder tap, deep link) is
  // remembered and restored after the flow.
  getIt<OnboardingGate>();
  // The version gate attaches behind the first frame: it needs the installed
  // version from PackageInfo. Fail-open — if this never lands, the gate never
  // blocks a route.
  unawaited(attachVersionGate());
  // Same for the language: the stored choice is read behind the first frame
  // and the root rebuilds when it lands (Arabic until then).
  unawaited(getIt<AppLocaleController>().load());
  // Appearance follows the same pattern: system until the stored choice lands.
  unawaited(getIt<AppThemeController>().load());
  // The prayer skin is opt-in; `fixed` (the shipped look) until the stored
  // choice lands.
  unawaited(getIt<PrayerSkinController>().load());
  // The first frame never waits for a plugin: the audio and notifications
  // plugins initialize behind the running app, and the app tolerates a
  // not-yet-initialized notifications binding (every call is a no-op until
  // the plugin reports ready).
  runApp(const QuranYahdiApp());
  unawaited(_initPlugins('${loc.recitationsTitle} — ${loc.appName}'));
}

/// The plugin bootstrap, off the first-frame path.
///
/// The order is the pre-refactor one: the plugins initialize first, then the
/// boot-only side effects that need them (the POST_NOTIFICATIONS grace needs
/// a ready binding, the reminder schedule needs the scheduler).
Future<void> _initPlugins(String audioChannelName) async {
  await Future.wait<void>([
    failOpenBootInit(
      'JustAudioBackground.init',
      () => BackgroundInitGuard.attempt(
        () => JustAudioBackground.init(
          androidNotificationChannelId:
              'com.mostafasayed.quranyahdi.channel.audio',
          androidNotificationChannelName: audioChannelName,
          androidNotificationOngoing: true,
        ),
      ),
      timeout: _bootAudioInitTimeout,
    ),
    failOpenBootInit(
      'NotificationsBinding.init',
      () => getIt<NotificationsBinding>().init(
        onTap: () => AppRouter.router.go(AppRoutes.home),
        onTapPayload: (payload) =>
            AppRouter.router.go(reminderRouteFor(payload) ?? AppRoutes.home),
        // The notification's "play adhan" action. The media session supplies
        // the stop control, so this never needs to open the app.
        onPlayAdhan: (trackId) => getIt<AdhanPlayer>().play(trackId),
      ),
      timeout: _bootNotificationsInitTimeout,
    ),
  ]);
  unawaited(requestBootNotificationGrace());
  unawaited(openReminderLaunchTarget());
  unawaited(playAdhanLaunchTarget());
  unawaited(openDeepLinkLaunchTarget());
  listenForDeepLinks();
  unawaited(runBootReminderSchedule());
  unawaited(registerBackgroundReminders());
  unawaited(warmReciterCatalog());
}

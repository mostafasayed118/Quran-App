import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show LazyDatabase;
import 'package:flutter/services.dart' show rootBundle;
import 'package:get_it/get_it.dart';
import 'package:meta/meta.dart';
import 'package:quran_yahdi/app/onboarding_gate.dart';
import 'package:quran_yahdi/app/prayer_period_controller.dart';
import 'package:quran_yahdi/app/router.dart';
import 'package:quran_yahdi/app/version_gate.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/db/connection.dart';
import 'package:quran_yahdi/core/domain/adhan_player.dart';
import 'package:quran_yahdi/core/domain/adhan_preferences.dart';
import 'package:quran_yahdi/core/domain/app_locale.dart';
import 'package:quran_yahdi/core/domain/app_theme.dart';
import 'package:quran_yahdi/core/domain/ayah_batch_lookup.dart';
import 'package:quran_yahdi/core/domain/ayah_lookup.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/daily_ayah.dart';
import 'package:quran_yahdi/core/domain/last_read.dart';
import 'package:quran_yahdi/core/domain/media_playback_control.dart';
import 'package:quran_yahdi/core/domain/onboarding_status.dart';
import 'package:quran_yahdi/core/domain/prayer_config.dart';
import 'package:quran_yahdi/core/domain/prayer_skin.dart';
import 'package:quran_yahdi/core/domain/prayer_times.dart';
import 'package:quran_yahdi/core/domain/pre_adhan_canceller.dart';
import 'package:quran_yahdi/core/domain/ramadan_calendar.dart';
import 'package:quran_yahdi/core/domain/read_cache_trimmer.dart';
import 'package:quran_yahdi/core/domain/reminder_diagnostics.dart';
import 'package:quran_yahdi/core/domain/reminders.dart';
import 'package:quran_yahdi/core/domain/store_listing.dart';
import 'package:quran_yahdi/core/domain/surah_playback.dart';
import 'package:quran_yahdi/core/domain/surah_virtue.dart';
import 'package:quran_yahdi/core/domain/version_ack_store.dart';
import 'package:quran_yahdi/core/domain/version_policy_source.dart';
import 'package:quran_yahdi/core/l10n/app_locale_controller.dart';
import 'package:quran_yahdi/core/platform/home_widget_updater.dart';
import 'package:quran_yahdi/core/platform/reminder_alarm_probe.dart';
import 'package:quran_yahdi/core/theme/app_theme_controller.dart';
import 'package:quran_yahdi/core/theme/prayer_skin_controller.dart';
import 'package:quran_yahdi/core/utils/daily_ayah_source.dart';
import 'package:quran_yahdi/core/utils/surah_virtue_source.dart';
import 'package:quran_yahdi/features/asma/data/asma_repository.dart';
import 'package:quran_yahdi/features/azkar/data/azkar_repository.dart';
import 'package:quran_yahdi/features/azkar/data/azkar_saved_state.dart';
import 'package:quran_yahdi/features/azkar/data/azkar_saved_state_repository.dart';
import 'package:quran_yahdi/features/backup/data/backup_service.dart';
import 'package:quran_yahdi/features/duas/data/dua_repository.dart';
import 'package:quran_yahdi/features/duas/data/ruqyah_repository.dart';
import 'package:quran_yahdi/features/feelings/data/feelings_repository.dart';
import 'package:quran_yahdi/features/hijri/data/hijri_offset_repository.dart';
import 'package:quran_yahdi/features/hijri/data/hijri_offset_source.dart';
import 'package:quran_yahdi/features/hijri/data/hijri_service.dart';
import 'package:quran_yahdi/features/library/data/catalog_repository.dart';
import 'package:quran_yahdi/features/library/data/hadith_bookmark_repository.dart';
import 'package:quran_yahdi/features/library/data/hadith_personal.dart';
import 'package:quran_yahdi/features/library/data/hadith_position_repository.dart';
import 'package:quran_yahdi/features/library/data/library_catalog.dart';
import 'package:quran_yahdi/features/library/data/pack_downloader.dart';
import 'package:quran_yahdi/features/library/data/pack_translation_search_source.dart';
import 'package:quran_yahdi/features/library/data/translation_search_source.dart';
import 'package:quran_yahdi/features/notifications/data/adhan_preferences_impl.dart';
import 'package:quran_yahdi/features/notifications/data/just_audio_adhan_player.dart';
import 'package:quran_yahdi/features/notifications/data/notifications_binding.dart';
import 'package:quran_yahdi/features/notifications/data/reminder_diagnostics_channel.dart';
import 'package:quran_yahdi/features/notifications/data/reminder_plan_store.dart';
import 'package:quran_yahdi/features/notifications/data/reminder_settings.dart';
import 'package:quran_yahdi/features/onboarding/data/onboarding_repository.dart';
import 'package:quran_yahdi/features/prayer/data/city_repository.dart';
import 'package:quran_yahdi/features/prayer/data/configured_prayer_times.dart';
import 'package:quran_yahdi/features/prayer/data/location_service.dart';
import 'package:quran_yahdi/features/prayer/data/prayer_config_repository.dart';
import 'package:quran_yahdi/features/qibla/data/compass_calibration.dart';
import 'package:quran_yahdi/features/qibla/data/heading_service.dart';
import 'package:quran_yahdi/features/qibla/data/qibla_service.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/bookmark_meta.dart';
import 'package:quran_yahdi/features/quran/data/bookmark_meta_repository.dart';
import 'package:quran_yahdi/features/quran/data/juz_index_source.dart';
import 'package:quran_yahdi/features/quran/data/juz_repository.dart';
import 'package:quran_yahdi/features/quran/data/last_read_repository.dart';
import 'package:quran_yahdi/features/quran/data/page_anchor_repository.dart';
import 'package:quran_yahdi/features/quran/data/page_anchor_source.dart';
import 'package:quran_yahdi/features/quran/data/quran_search_repository.dart';
import 'package:quran_yahdi/features/quran/data/reader_layout_source.dart';
import 'package:quran_yahdi/features/quran/data/reader_settings_repository.dart';
import 'package:quran_yahdi/features/quran/data/reader_settings_source.dart';
import 'package:quran_yahdi/features/quran/data/surah_repository.dart';
import 'package:quran_yahdi/features/quran/data/surah_source.dart';
import 'package:quran_yahdi/features/quran/data/uthmani_text_source.dart';
import 'package:quran_yahdi/features/quran/domain/quran_search_source.dart';
import 'package:quran_yahdi/features/ramadan/data/qada_repository.dart';
import 'package:quran_yahdi/features/ramadan/data/qada_source.dart';
import 'package:quran_yahdi/features/recitation/data/audio_downloader.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_repository.dart';
import 'package:quran_yahdi/features/recitation/playback/background_init_guard.dart';
import 'package:quran_yahdi/features/recitation/playback/just_audio_playback_service.dart';
import 'package:quran_yahdi/features/recitation/playback/playback_service.dart';
import 'package:quran_yahdi/features/recitation/presentation/downloads/downloads_cubit.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_cubit.dart';
import 'package:quran_yahdi/features/settings/data/app_locale_repository.dart';
import 'package:quran_yahdi/features/settings/data/app_theme_repository.dart';
import 'package:quran_yahdi/features/settings/data/prayer_skin_repository.dart';
import 'package:quran_yahdi/features/tasbih/data/tasbih_repository.dart';
import 'package:quran_yahdi/features/tracker/data/khatma_repository.dart';
import 'package:quran_yahdi/features/tracker/data/prayer_log_repository.dart';
import 'package:quran_yahdi/features/update/data/review_service.dart';
import 'package:quran_yahdi/features/update/data/version_ack_store.dart';
import 'package:quran_yahdi/features/update/data/version_policy_service.dart';

part 'injector_feature_registrations.dart';
part 'injector_app_registrations.dart';

/// The app layer is the composition root: it is the only place allowed to
/// know every feature at once (core never imports a feature).
final getIt = GetIt.instance;

bool _configured = false;

/// Fallback city catalog: the city repository is always registered, so a
/// boot without the cities asset degrades to "no city picked" instead of a
/// null-registration crash on the first route that resolves it.
Future<List<Map<String, dynamic>>> _emptyCitiesLoader() async =>
    const <Map<String, dynamic>>[];

/// Fallback content catalogs: the azkar/duas/ruqyah/asma/library repositories
/// are always registered, so a boot (or a test) without their bundled assets
/// degrades to the feature's empty state instead of a missing-registration
/// crash on the first route that resolves them.
Future<List<Map<String, dynamic>>> _emptyRowsLoader() async =>
    const <Map<String, dynamic>>[];

/// The azkar catalog is an object (`{'collections': [...]}`), not a list.
Future<Map<String, dynamic>> _emptyAzkarLoader() async =>
    const <String, dynamic>{'collections': <Map<String, dynamic>>[]};

/// Registers every feature's dependencies in the app's service locator.
///
/// This is the composition root: it is the ONLY layer allowed to know all
/// the features at once (core never imports a feature, and a feature never
/// imports the app layer).
///
/// Registration rules:
/// - a repository, a service or a port is a LAZY SINGLETON — one instance
///   for the whole app lifetime;
/// - a route-scoped cubit is never registered here: the router's
///   `RouteCubitScope` creates one instance per entry and closes it on exit,
///   because a shared instance would leak state between two visits to the route.
///
/// The optional loader arguments are the seam for boot (assets) and for the
/// tests; a loader left out means that feature registers its empty fallback,
/// so the screen degrades to its empty state instead of crashing on a missing
/// registration. [PackDownloader] is the exception: it needs a writable root,
/// so it registers only when both the catalog and the root resolver are
/// passed, and its routes redirect home while it is absent.
///
/// Calling it twice is a no-op: the second call returns immediately.
Future<void> configureDependencies({
  Future<Directory> Function()? audioRootResolver,
  Future<List<Map<String, dynamic>>> Function()? citiesLoader,
  Future<Map<String, dynamic>> Function()? azkarLoader,
  Future<List<Map<String, dynamic>>> Function()? duasLoader,
  Future<List<Map<String, dynamic>>> Function()? ruqyahLoader,
  Future<List<Map<String, dynamic>>> Function()? asmaLoader,
  Future<List<Map<String, dynamic>>> Function()? libraryCatalogLoader,
  Future<Directory> Function()? libraryRootResolver,
}) async {
  if (_configured) return;
  getIt.registerLazySingleton<AppDatabase>(
    () => AppDatabase(LazyDatabase(openAppDatabase)),
  );
  final db = getIt<AppDatabase>();

  _registerQuran(db);
  _registerFeelings(db);
  _registerRecitation(db, audioRootResolver);
  _registerPrayerAndNotifications(db, citiesLoader);
  _registerWorship(db, azkarLoader, duasLoader, ruqyahLoader, asmaLoader);
  _registerLibraryAndHadith(db, libraryCatalogLoader, libraryRootResolver);
  _registerBackup(db);
  _registerOnboardingAndSettings(db);
  _registerVersionGate(db);

  _configured = true;
}

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_yahdi/core/domain/ayah_lookup.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/daily_ayah.dart';
import 'package:quran_yahdi/core/domain/last_read.dart';
import 'package:quran_yahdi/core/domain/prayer_config.dart';
import 'package:quran_yahdi/core/domain/prayer_times.dart';
import 'package:quran_yahdi/core/domain/ramadan_calendar.dart';
import 'package:quran_yahdi/core/l10n/app_localizations_digits.dart';
import 'package:quran_yahdi/core/l10n/platform_localizations.dart';
import 'package:quran_yahdi/core/l10n/prayer_names.dart';
import 'package:quran_yahdi/core/platform/home_widget_updater.dart';
import 'package:quran_yahdi/core/utils/app_log.dart';
import 'package:quran_yahdi/core/utils/arabic_numbers.dart';
import 'package:quran_yahdi/core/utils/city_clock.dart';

import 'home_state.dart';

/// Everything the dashboard needs from the day: the next prayer, the full
/// schedule, the Hijri date and the selected city.
typedef _PrayerDay = ({
  NextPrayerCard? next,
  List<PrayerChoice> today,
  HijriToday? hijri,
  DailyAyah? daily,
  City? city,
});

/// The home screen's cards: the last-read ayah, the next prayer, today's
/// schedule and the Hijri date.
class HomeCubit extends Cubit<HomeState> {
  /// Creates the cubit; the constructor is side-effect free and does no
  /// work — [start] performs the first load.
  HomeCubit({
    required LastReadMarker lastRead,
    required AyahLookup ayahs,
    required PrayerTimesPort prayer,
    required CitySource city,
    Future<RamadanCalendar> Function()? hijriCalendar,
    DailyAyahSource? dailyAyah,
    Stream<PrayerConfig>? configChanges,
    HomeWidgetUpdater? widgetUpdater,
  }) : _lastRead = lastRead,
       _ayahs = ayahs,
       _prayer = prayer,
       _city = city,
       _hijriCalendar = hijriCalendar,
       _dailyAyah = dailyAyah,
       _configChanges = configChanges,
       _widgetUpdater = widgetUpdater,
       super(const HomeState.loading());

  /// Starts the route-scoped load; the constructor intentionally does no
  /// work. The route scope calls this once, from the widget lifecycle.
  Future<void> start() async {
    final changes = _configChanges;
    if (changes != null) {
      _configSub ??= changes.listen((_) {
        if (!isClosed) unawaited(reload());
      });
    }
    await reload();
  }

  final LastReadMarker _lastRead;
  final AyahLookup _ayahs;
  final PrayerTimesPort _prayer;
  final CitySource _city;
  final Future<RamadanCalendar> Function()? _hijriCalendar;
  final DailyAyahSource? _dailyAyah;
  final Stream<PrayerConfig>? _configChanges;
  final HomeWidgetUpdater? _widgetUpdater;
  StreamSubscription<PrayerConfig>? _configSub;

  /// Monotonic token: only the newest [reload] may emit, so a slow older
  /// load can never overwrite the result of a newer one.
  int _reloadSeq = 0;

  /// The coalescing queue: one drain in flight, at most one rerun requested.
  Future<void>? _reloadInFlight;
  bool _reloadRequested = false;

  /// Wakes the card when the shown prayer time passes; a Home screen left
  /// open must not keep advertising a past prayer as "next".
  Timer? _nextPrayerRefresh;

  /// Loads both cards and emits the ready state.
  ///
  /// Overlapping requests (resume, pop-back, return-to-home can all fire in
  /// one frame) coalesce: at most one rerun is queued behind the in-flight
  /// load, and every caller awaits the whole drain. The two reads are
  /// independent and run concurrently; the first failure wins and emits
  /// [HomeState.failed] (the other chain is consumed, never an unhandled
  /// async error).
  Future<void> reload() {
    _reloadRequested = true;
    final inFlight = _reloadInFlight;
    if (inFlight != null) return inFlight;
    final run = _drainReloads();
    _reloadInFlight = run;
    return run.whenComplete(() {
      if (identical(_reloadInFlight, run)) _reloadInFlight = null;
    });
  }

  Future<void> _drainReloads() async {
    while (_reloadRequested) {
      _reloadRequested = false;
      await _reloadOnce();
    }
  }

  Future<void> _reloadOnce() async {
    final seq = ++_reloadSeq;
    _nextPrayerRefresh?.cancel();
    try {
      // The two cards are independent. The LIST form of Future.wait completes
      // with the first error and consumes the rest, so a second failing chain
      // can never surface as an unhandled async error.
      final results = await Future.wait<Object?>([
        _loadLastReadCard(),
        _loadPrayerDay(),
      ]);
      final lastReadCard = results[0] as LastReadCard?;
      final prayerDay = results[1] as _PrayerDay;
      final nextPrayerCard = prayerDay.next;
      final selected = prayerDay.city;
      if (isClosed || seq != _reloadSeq) return;
      emit(
        HomeState.ready(
          lastRead: lastReadCard,
          nextPrayer: nextPrayerCard,
          todayPrayers: prayerDay.today,
          hijri: prayerDay.hijri,
          dailyAyah: prayerDay.daily,
          cityTimezone: selected?.timezone,
          cityNameEn: selected?.nameEn,
        ),
      );
      await _syncWidget(nextPrayerCard, selected?.timezone);
      _scheduleNextPrayerRefresh(nextPrayerCard);
    } on Object catch (error, stackTrace) {
      appLog(
        'home load failed',
        name: 'quran_yahdi/home',
        error: error,
        stackTrace: stackTrace,
      );
      if (isClosed || seq != _reloadSeq) return;
      emit(const HomeState.failed());
    }
  }

  Future<LastReadCard?> _loadLastReadCard() async {
    final ayahId = await _lastRead.loadAyahId();
    if (ayahId == null) return null;
    final ayah = await _ayahs.ayahRefById(ayahId);
    if (ayah == null) return null;
    final surah = await _ayahs.surahRefById(ayah.surahId);
    if (surah == null) return null;
    return (
      surahId: ayah.surahId,
      surahName: surah.nameAr,
      ayahNumber: ayah.numberInSurah,
    );
  }

  Future<_PrayerDay> _loadPrayerDay() async {
    final selected = await _city.selectedCity();
    // Build the schedule from the city's calendar date, not the device's:
    // near midnight the two differ and the device date is up to 24 h off.
    // cityWallClock keeps the real instant (for the isAfter comparison) while
    // giving the city's year/month/day (for the day the schedule is built for).
    final cityNow = cityWallClock(DateTime.now(), selected?.timezone);
    final hijri = await _loadHijri(cityNow);
    final daily = await _loadDailyAyah(cityNow);
    if (selected == null) {
      return (
        next: null,
        today: const <PrayerChoice>[],
        hijri: hijri,
        daily: daily,
        city: null,
      );
    }
    final next = _prayer.nextPrayer(selected.coordinates, cityNow);
    return (
      next: (name: next.name, time: next.time, cityName: selected.nameAr),
      today: _prayer.today(selected.coordinates, cityNow),
      hijri: hijri,
      daily: daily,
      city: selected,
    );
  }

  /// The curated ayah for [cityNow]'s day.
  ///
  /// Best-effort like [_loadHijri]: a missing list or a failing source hides
  /// the card instead of failing the whole dashboard.
  Future<DailyAyah?> _loadDailyAyah(DateTime cityNow) async {
    final source = _dailyAyah;
    if (source == null) return null;
    try {
      return await source.forDate(cityNow);
    } on Object catch (error, stackTrace) {
      appLog(
        'home daily ayah failed',
        name: 'quran_yahdi/home',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// The Hijri date at [cityNow].
  ///
  /// [hijriCalendar] builds a conversion instance that already carries the
  /// saved local correction, so Home never applies the offset on top of a
  /// shared service. A failed build or conversion hides the date instead of
  /// failing the whole dashboard.
  Future<HijriToday?> _loadHijri(DateTime cityNow) async {
    final build = _hijriCalendar;
    if (build == null) return null;
    try {
      final calendar = await build();
      return calendar.hijriDate(cityNow);
    } on Object catch (error, stackTrace) {
      appLog(
        'home hijri date failed',
        name: 'quran_yahdi/home',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Mirrors the next prayer into the Android home-screen widget.
  ///
  /// Best-effort: a missing card or updater is a no-op, and a platform failure
  /// is logged instead of failing the home load.
  Future<void> _syncWidget(NextPrayerCard? card, String? timezone) async {
    final updater = _widgetUpdater;
    if (card == null || updater == null) return;
    final loc = platformLocalizations();
    try {
      await updater.update(
        appName: loc.appName,
        label: loc.nextPrayer,
        prayer: card.name.label(loc),
        time: formatHm(
          cityWallClock(card.time, timezone),
          arabicIndic: loc.usesArabicIndicDigits,
        ),
        city: card.cityName,
      );
    } on Object catch (error, stackTrace) {
      appLog(
        'home widget sync failed',
        name: 'quran_yahdi/home',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  void _scheduleNextPrayerRefresh(NextPrayerCard? card) {
    _nextPrayerRefresh?.cancel();
    if (card == null) return;
    final delay = card.time.difference(DateTime.now());
    if (delay.isNegative) return;
    _nextPrayerRefresh = Timer(delay + const Duration(seconds: 1), () {
      if (!isClosed) unawaited(reload());
    });
  }

  @override
  Future<void> close() async {
    await _configSub?.cancel();
    _nextPrayerRefresh?.cancel();
    return super.close();
  }
}

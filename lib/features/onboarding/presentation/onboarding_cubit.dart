import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/prayer_config.dart';
import 'package:quran_yahdi/core/domain/reminders.dart';
import 'package:quran_yahdi/core/utils/app_log.dart';

import '../../../core/domain/onboarding_status.dart';
import 'onboarding_state.dart';

/// Drives the setup flow: the welcome page, the city and method step, the
/// reminder step and the flag.
///
/// Every step is optional. The flow never gates the app — finishing or
/// skipping only stops Home from advertising it.
class OnboardingCubit extends Cubit<OnboardingState> {
  /// Creates the cubit; the constructor is side-effect free and does no work
  /// — [start] performs the first read.
  OnboardingCubit({
    required CitySource city,
    required OnboardingStatusSource status,
    required ReminderSchedulerPort reminders,
    required PrayerConfigSource prayerConfig,
  }) : _city = city,
       _status = status,
       _reminders = reminders,
       _prayerConfig = prayerConfig,
       super(const OnboardingState.loading());

  final CitySource _city;
  final OnboardingStatusSource _status;
  final ReminderSchedulerPort _reminders;
  final PrayerConfigSource _prayerConfig;

  /// The configuration the method selector builds on, kept so two quick
  /// selections cannot save the older one back.
  PrayerConfig? _config;

  /// Reads the flag, the current step status and the calculation method.
  Future<void> start() async {
    final completed = await _readCompleted();
    if (isClosed) return;
    if (completed) {
      emit(const OnboardingState.ready(completed: true));
      return;
    }
    final city = await _readCity();
    if (isClosed) return;
    final config = await _readConfig();
    if (isClosed) return;
    emit(
      OnboardingState.ready(
        citySelected: city != null,
        cityName: city?.nameAr,
        city: city,
        method: config.method,
      ),
    );
  }

  /// Moves from the welcome page to the setup step.
  void next() {
    final state = this.state;
    if (state is! OnboardingReady || state.completed) return;
    if (state.step == OnboardingStep.setup) return;
    emit(state.copyWith(step: OnboardingStep.setup));
  }

  /// Returns to the welcome page.
  void back() {
    final state = this.state;
    if (state is! OnboardingReady || state.completed) return;
    if (state.step == OnboardingStep.welcome) return;
    emit(state.copyWith(step: OnboardingStep.welcome));
  }

  /// Re-reads the city after the picker pops (the user may have changed it).
  Future<void> refreshCity() async {
    final state = this.state;
    if (state is! OnboardingReady || state.completed) return;
    final city = await _readCity();
    if (isClosed) return;
    emit(
      state.copyWith(
        citySelected: city != null,
        cityName: city?.nameAr,
        city: city,
      ),
    );
  }

  /// The quick-pick cities for the setup step's preset chips.
  Future<List<City>> presetCities() async {
    try {
      return await _city.presets();
    } on Object catch (error, stackTrace) {
      appLog(
        'onboarding city presets failed',
        name: 'quran_yahdi/onboarding',
        error: error,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  /// Filters the catalog for the setup step's inline city search.
  Future<List<City>> searchCities(String query) async {
    try {
      return await _city.search(query);
    } on Object catch (error, stackTrace) {
      appLog(
        'onboarding city search failed',
        name: 'quran_yahdi/onboarding',
        error: error,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  /// Persists [city] from a preset chip or a search result and marks the
  /// city step done. A failed write keeps the previous selection.
  Future<void> selectCity(City city) async {
    final state = this.state;
    if (state is! OnboardingReady || state.completed) return;
    try {
      await _city.select(city);
    } on Object catch (error, stackTrace) {
      appLog(
        'onboarding city write failed',
        name: 'quran_yahdi/onboarding',
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }
    if (isClosed) return;
    final latest = this.state;
    if (latest is! OnboardingReady) return;
    emit(
      latest.copyWith(citySelected: true, cityName: city.nameAr, city: city),
    );
  }

  /// Persists [method] for the prayer-time calculations.
  ///
  /// A failed write keeps the previous selection; the sheet closes either way
  /// and the card still shows what is actually stored.
  Future<void> setMethod(PrayerCalculationMethod method) async {
    final state = this.state;
    if (state is! OnboardingReady || state.completed) return;
    final current = _config ?? await _readConfig();
    if (isClosed) return;
    if (current.method == method) {
      final latest = this.state;
      if (latest is! OnboardingReady) return;
      emit(latest.copyWith(method: method));
      return;
    }
    final next = current.copyWith(method: method);
    try {
      await _prayerConfig.save(next);
      _config = next;
    } on Object catch (error, stackTrace) {
      appLog(
        'onboarding calculation method write failed',
        name: 'quran_yahdi/onboarding',
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }
    if (isClosed) return;
    final latest = this.state;
    if (latest is! OnboardingReady) return;
    emit(latest.copyWith(method: method));
  }

  /// Asks the OS for the notification permission through the reminder seam.
  Future<void> requestReminders() async {
    final state = this.state;
    if (state is! OnboardingReady || state.completed) return;
    var granted = false;
    try {
      granted = await _reminders.ensurePermissions();
    } on Object catch (error, stackTrace) {
      appLog(
        'onboarding permission request failed',
        name: 'quran_yahdi/onboarding',
        error: error,
        stackTrace: stackTrace,
      );
    }
    if (isClosed) return;
    final current = this.state;
    if (current is! OnboardingReady) return;
    emit(current.copyWith(remindersGranted: granted));
  }

  /// Stores the flag (finish or skip) and emits the completed state.
  Future<void> finish() async {
    final state = this.state;
    if (state is OnboardingReady && state.completed) return;
    try {
      await _status.markCompleted();
    } on Object catch (error, stackTrace) {
      appLog(
        'onboarding flag write failed',
        name: 'quran_yahdi/onboarding',
        error: error,
        stackTrace: stackTrace,
      );
    }
    if (isClosed) return;
    final current = this.state;
    emit(
      current is OnboardingReady
          ? current.copyWith(completed: true)
          : const OnboardingState.ready(completed: true),
    );
  }

  Future<bool> _readCompleted() async {
    try {
      return await _status.isCompleted();
    } on Object catch (error, stackTrace) {
      appLog(
        'onboarding flag read failed',
        name: 'quran_yahdi/onboarding',
        error: error,
        stackTrace: stackTrace,
      );
      // Never nag a user we cannot read: treat the flow as done.
      return true;
    }
  }

  Future<City?> _readCity() async {
    try {
      return await _city.selectedCity();
    } on Object catch (error, stackTrace) {
      appLog(
        'onboarding city read failed',
        name: 'quran_yahdi/onboarding',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<PrayerConfig> _readConfig() async {
    try {
      final config = await _prayerConfig.load();
      _config = config;
      return config;
    } on Object catch (error, stackTrace) {
      appLog(
        'onboarding calculation method read failed',
        name: 'quran_yahdi/onboarding',
        error: error,
        stackTrace: stackTrace,
      );
      return _config ?? PrayerConfig.egyptian;
    }
  }
}

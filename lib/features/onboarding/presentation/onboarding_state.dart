import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/domain/city.dart';
import '../../../core/domain/prayer_config.dart';

part 'onboarding_state.freezed.dart';

/// Where the two-step flow currently is.
enum OnboardingStep {
  /// The welcome page: what the app offers, before any setup.
  welcome,

  /// City, calculation method and reminders.
  setup,
}

/// The setup flow's state: what is already done and whether it was dismissed.
@freezed
sealed class OnboardingState with _$OnboardingState {
  /// The first read is in flight.
  const factory OnboardingState.loading() = OnboardingLoading;

  /// The steps are known.
  ///
  /// [completed] is true once the flag is stored, so the screen can pop and
  /// Home stops advertising the flow.
  const factory OnboardingState.ready({
    @Default(OnboardingStep.welcome) OnboardingStep step,
    @Default(false) bool citySelected,
    @Default(null) String? cityName,
    @Default(null) City? city,
    @Default(PrayerCalculationMethod.egyptian) PrayerCalculationMethod method,
    @Default(false) bool remindersGranted,
    @Default(false) bool completed,
  }) = OnboardingReady;
}

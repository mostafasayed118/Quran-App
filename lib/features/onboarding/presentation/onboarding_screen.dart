import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/prayer_config.dart';
import '../../../../core/l10n/app_localizations_digits.dart';
import '../../../../core/l10n/prayer_methods.dart';
import '../../../../core/theme/app_icon_size.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_routes.dart';
import '../../../../core/utils/insets.dart';
import '../../../../core/widgets/app_content_frame.dart';
import '../../../../core/widgets/loading_and_error_views.dart';
import '../../../../l10n/app_localizations.dart';
import 'onboarding_cubit.dart';
import 'onboarding_state.dart';

/// The first-run setup: a welcome page, then city, calculation method and
/// reminders.
///
/// Deliberately a normal pushable route, not a boot gate: the app is usable
/// without it (Quran reading never needs a city), and Home advertises it until
/// the user finishes or skips.
class OnboardingScreen extends StatelessWidget {
  /// Creates the screen.
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return BlocConsumer<OnboardingCubit, OnboardingState>(
      listenWhen: (previous, current) =>
          current is OnboardingReady &&
          current.completed &&
          (previous is! OnboardingReady || !previous.completed),
      listener: (context, state) {
        if (context.canPop()) context.pop();
      },
      builder: (context, state) {
        final ready = state is OnboardingReady ? state : null;
        final showBack =
            ready != null &&
            !ready.completed &&
            ready.step == OnboardingStep.setup;
        return Scaffold(
          appBar: AppBar(
            title: Text(loc.onboardingTitle),
            leading: showBack
                ? IconButton(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: loc.backTooltip,
                    onPressed: () => context.read<OnboardingCubit>().back(),
                  )
                : null,
            actions: [
              if (ready != null && !ready.completed)
                TextButton(
                  onPressed: () => context.read<OnboardingCubit>().finish(),
                  child: Text(loc.onboardingSkip),
                ),
            ],
          ),
          body: AppContentFrame.form(
            child: switch (state) {
              OnboardingLoading() => const LoadingView(),
              final OnboardingReady ready => _Body(ready: ready),
            },
          ),
        );
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.ready});

  final OnboardingReady ready;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: appScrollPadding(context, const EdgeInsets.all(AppSpacing.lg)),
      children: [
        _ProgressHeader(step: ready.step),
        const SizedBox(height: AppSpacing.lg),
        if (ready.step == OnboardingStep.welcome)
          const _WelcomeStep()
        else
          _SetupStep(ready: ready),
      ],
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({required this.step});

  final OnboardingStep step;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final atSetup = step == OnboardingStep.setup;
    return Row(
      children: [
        const _ProgressBar(active: true, wide: true),
        const SizedBox(width: AppSpacing.xs),
        _ProgressBar(active: atSetup, wide: atSetup),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            atSetup ? loc.onboardingStepTwoOfTwo : loc.onboardingStepOneOfTwo,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.active, required this.wide});

  final bool active;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: wide ? AppSpacing.xl + AppSpacing.sm : AppSpacing.sm,
      height: AppSpacing.xs + 2,
      decoration: BoxDecoration(
        color: active ? colors.primary : colors.surfaceContainerHighest,
        borderRadius: AppRadius.pillAll,
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep();

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final cubit = context.read<OnboardingCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.auto_awesome,
              color: colors.secondary,
              size: AppIconSize.sm,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                loc.onboardingWelcomeEyebrow,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          loc.onboardingWelcomeTitle,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          loc.onboardingWelcomeBody,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.lg),
        _FeatureRow(
          icon: Icons.menu_book,
          color: colors.primary,
          title: loc.onboardingFeatureMushafTitle,
          body: loc.onboardingFeatureMushafBody,
        ),
        const SizedBox(height: AppSpacing.sm),
        _FeatureRow(
          icon: Icons.graphic_eq,
          color: colors.secondary,
          title: loc.onboardingFeatureRecitationTitle,
          body: loc.onboardingFeatureRecitationBody,
        ),
        const SizedBox(height: AppSpacing.sm),
        _FeatureRow(
          icon: Icons.mosque,
          color: colors.tertiary,
          title: loc.onboardingFeaturePrayerTitle,
          body: loc.onboardingFeaturePrayerBody,
        ),
        const SizedBox(height: AppSpacing.sm),
        _FeatureRow(
          icon: Icons.location_on,
          color: colors.primary,
          title: loc.onboardingCitySectionTitle,
          body: loc.onboardingFeatureCityBody,
        ),
        const SizedBox(height: AppSpacing.xl),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: cubit.next,
            child: Text(loc.onboardingContinue),
          ),
        ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: AppSpacing.xl + AppSpacing.lg + AppSpacing.xs,
              height: AppSpacing.xl + AppSpacing.lg + AppSpacing.xs,
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: AppRadius.mdAll,
              ),
              child: Icon(icon, color: color, size: AppIconSize.xl),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTheme.cardTitle),
                  const SizedBox(height: 2),
                  Text(body, style: AppTheme.mutedFootnote(context)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SetupStep extends StatelessWidget {
  const _SetupStep({required this.ready});

  final OnboardingReady ready;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final cubit = context.read<OnboardingCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CityCard(ready: ready),
        const SizedBox(height: AppSpacing.sm),
        _MethodCard(method: ready.method),
        const SizedBox(height: AppSpacing.sm),
        _StepCard(
          icon: Icons.notifications_active_outlined,
          title: ready.remindersGranted
              ? loc.onboardingEnabled
              : loc.onboardingRemindersTitle,
          subtitle: loc.onboardingRemindersBody,
          done: ready.remindersGranted,
          actionLabel: ready.remindersGranted ? null : loc.onboardingAllow,
          onTap: cubit.requestReminders,
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(onPressed: cubit.finish, child: Text(loc.onboardingStart)),
        const SizedBox(height: AppSpacing.md),
        Text(
          loc.onboardingFootnote,
          textAlign: TextAlign.center,
          style: AppTheme.mutedFootnote(context),
        ),
      ],
    );
  }
}

class _CityCard extends StatelessWidget {
  const _CityCard({required this.ready});

  final OnboardingReady ready;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final cubit = context.read<OnboardingCubit>();
    final city = ready.city;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: () async {
          await context.push(AppRoutes.onboardingCity);
          await cubit.refreshCity();
        },
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.place_outlined, color: colors.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      loc.onboardingCitySectionTitle,
                      style: AppTheme.cardTitle,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Text(
                      loc.onboardingCityPrecision,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.onSecondaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                loc.onboardingFeatureCityBody,
                style: AppTheme.mutedFootnote(context),
              ),
              const SizedBox(height: AppSpacing.md),
              if (ready.citySelected) ...[
                Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      color: colors.secondary,
                      size: AppIconSize.md,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        loc.onboardingCityDone(ready.cityName ?? ''),
                        style: AppTheme.cardTitle,
                      ),
                    ),
                  ],
                ),
                if (city != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Icon(
                        Icons.explore_outlined,
                        color: colors.onSurfaceVariant,
                        size: AppIconSize.sm,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          loc.onboardingCoordinatesHemis(
                            loc.digits(city.lat.abs().toStringAsFixed(4)),
                            city.lat >= 0 ? 'N' : 'S',
                            loc.digits(city.lng.abs().toStringAsFixed(4)),
                            city.lng >= 0 ? 'E' : 'W',
                          ),
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.end,
                          style: AppTheme.mutedFootnote(context),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    loc.onboardingChangeCity,
                    style: TextStyle(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ] else
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    loc.selectCity,
                    style: TextStyle(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({required this.method});

  final PrayerCalculationMethod method;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: () => _showMethodSheet(context, method),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.calculate_outlined, color: colors.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      loc.prayerCalcMethod,
                      style: AppTheme.cardTitle,
                    ),
                  ),
                  Text(
                    loc.onboardingChange,
                    style: TextStyle(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                prayerMethodLabel(loc, method),
                style: TextStyle(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showMethodSheet(
  BuildContext context,
  PrayerCalculationMethod selected,
) {
  final cubit = context.read<OnboardingCubit>();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      final loc = AppLocalizations.of(sheetContext);
      final colors = Theme.of(sheetContext).colorScheme;
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Text(
                loc.prayerCalcMethod,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            for (final method in PrayerCalculationMethod.values)
              ListTile(
                title: Text(prayerMethodLabel(loc, method)),
                selected: method == selected,
                trailing: method == selected
                    ? Icon(Icons.check, color: colors.primary)
                    : null,
                onTap: () {
                  Navigator.pop(sheetContext);
                  cubit.setMethod(method);
                },
              ),
          ],
        ),
      );
    },
  );
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.icon,
    required this.title,
    required this.done,
    required this.onTap,
    this.actionLabel,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool done;

  /// Optional label for the inline action; null hides the action row (the
  /// whole card stays tappable).
  final String? actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: done ? colors.secondary : colors.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: AppTheme.cardTitle),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: AppTheme.mutedFootnote(context),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (done)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: Icon(
                        Icons.check_circle,
                        color: colors.secondary,
                        size: AppIconSize.lg,
                      ),
                    ),
                  if (actionLabel != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: AppSpacing.sm,
                      ),
                      child: Text(
                        actionLabel!,
                        style: TextStyle(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

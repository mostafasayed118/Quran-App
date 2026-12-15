import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/domain/city.dart';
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

part 'onboarding_steps.dart';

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
        Text(loc.onboardingWelcomeTitle, style: AppTheme.display),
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

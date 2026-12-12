import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/domain/city.dart';
import '../../../../core/l10n/app_localizations_digits.dart';
import '../../../../core/l10n/prayer_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/arabic_numbers.dart';
import '../../../../core/utils/city_clock.dart';
import '../../../../core/utils/insets.dart';
import '../../../../core/utils/pager_icons.dart';
import '../../../../core/widgets/app_content_frame.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_pane.dart';
import '../../../../core/widgets/loading_and_error_views.dart';
import '../../../../l10n/app_localizations.dart';
import 'prayer_month_cubit.dart';
import 'prayer_month_state.dart';

/// A read-only month of prayer times for the selected city.
class PrayerMonthScreen extends StatelessWidget {
  /// Creates the screen.
  const PrayerMonthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final cubit = context.read<PrayerMonthCubit>();
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.monthlyTimetable),
        actions: [
          // State-aware share: disabled whenever there is nothing to share,
          // so the button can never be tapped into silence. Sharing itself
          // (monthTimetableText + SharePlus) is unchanged.
          BlocBuilder<PrayerMonthCubit, PrayerMonthState>(
            buildWhen: (previous, current) =>
                canShareMonth(previous) != canShareMonth(current),
            builder: (context, state) => IconButton(
              tooltip: loc.shareMonth,
              icon: const Icon(Icons.share_outlined),
              onPressed: canShareMonth(state)
                  ? () => _shareMonth(context)
                  : null,
            ),
          ),
          IconButton(
            tooltip: loc.previousMonth,
            icon: Icon(pagerChevronFor(next: false)),
            onPressed: cubit.previousMonth,
          ),
          IconButton(
            tooltip: loc.nextMonth,
            icon: Icon(pagerChevronFor(next: true)),
            onPressed: cubit.nextMonth,
          ),
        ],
      ),
      body: AppContentFrame(
        child: BlocBuilder<PrayerMonthCubit, PrayerMonthState>(
          builder: (context, state) => switch (state) {
            PrayerMonthLoading() => const LoadingView(),
            PrayerMonthFailed() => errorPane(loc, onRetry: cubit.start),
            PrayerMonthReady(:final city, :final days)
                when city == null || days.isEmpty =>
              EmptyState(loc.noCity, icon: Icons.location_off_outlined),
            PrayerMonthReady(
              :final city,
              :final year,
              :final month,
              :final days,
            ) =>
              _MonthList(
                year: year,
                month: month,
                days: days,
                timezone: city?.timezone,
              ),
          },
        ),
      ),
    );
  }

  Future<void> _shareMonth(BuildContext context) async {
    final rawState = context.read<PrayerMonthCubit>().state;
    if (rawState is! PrayerMonthReady) return;
    final state = rawState;
    if (!canShareMonth(state)) {
      return;
    }
    final loc = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    await SharePlus.instance.share(
      ShareParams(
        text: monthTimetableText(
          loc: loc,
          material: material,
          cityName: cityDisplayName(state.city!, loc.localeName),
          year: state.year,
          month: state.month,
          days: state.days,
          timezone: state.city!.timezone,
        ),
      ),
    );
  }
}

/// True when [state] carries a shareable month: Ready, with a city and at
/// least one day. Drives the AppBar share button's enabled state.
@visibleForTesting
bool canShareMonth(PrayerMonthState state) =>
    state is PrayerMonthReady && state.city != null && state.days.isNotEmpty;

/// The month as plain text, for the share sheet.
///
/// Pure so the timetable formatting is testable without the platform share
/// channel; the screen only supplies the localized month, city and days.
@visibleForTesting
String monthTimetableText({
  required AppLocalizations loc,
  required MaterialLocalizations material,
  required String cityName,
  required int year,
  required int month,
  required List<PrayerMonthDay> days,
  String? timezone,
}) {
  final buffer = StringBuffer()
    ..writeln(loc.monthlyTimetable)
    ..writeln('$cityName — ${material.formatMonthYear(DateTime(year, month))}')
    ..writeln();
  for (final day in days) {
    buffer.writeln(material.formatMediumDate(day.date));
    for (final prayer in day.prayers) {
      buffer.writeln(
        '${prayer.name.label(loc)} '
        '${formatHm(cityWallClock(prayer.time, timezone), arabicIndic: loc.usesArabicIndicDigits)}',
      );
    }
    buffer.writeln();
  }
  return buffer.toString().trimRight();
}

class _MonthList extends StatelessWidget {
  const _MonthList({
    required this.year,
    required this.month,
    required this.days,
    this.timezone,
  });

  final int year;
  final int month;
  final List<PrayerMonthDay> days;
  final String? timezone;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final months = MaterialLocalizations.of(context);
    return ListView.builder(
      padding: EdgeInsets.only(bottom: appBottomInset(context)),
      itemCount: days.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Text(
              months.formatMonthYear(DateTime(year, month)),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          );
        }
        final day = days[index - 1];
        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                months.formatMediumDate(day.date),
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final prayer in day.prayers)
                    Text(
                      '${prayer.name.label(loc)} ${formatHm(cityWallClock(prayer.time, timezone), arabicIndic: loc.usesArabicIndicDigits)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
              const Divider(height: AppSpacing.lg),
            ],
          ),
        );
      },
    );
  }
}

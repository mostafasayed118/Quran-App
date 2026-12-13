import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_localizations_digits.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_strokes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/utils/insets.dart';
import '../../../../core/utils/pager_icons.dart';
import '../../../../core/widgets/app_content_frame.dart';
import '../../../../core/widgets/error_pane.dart';
import '../../../../core/widgets/loading_and_error_views.dart';
import '../../../../l10n/app_localizations.dart';
import '../data/hijri_service.dart';
import 'hijri_cubit.dart';
import 'hijri_state.dart';

class HijriScreen extends StatelessWidget {
  const HijriScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(loc.hijriCalendar)),
      body: AppContentFrame(
        child: BlocBuilder<HijriCubit, HijriState>(
          builder: (context, state) => switch (state) {
            HijriLoading() => const LoadingView(),
            HijriFailed() => errorPane(
              loc,
              onRetry: context.read<HijriCubit>().start,
            ),
            HijriReady(
              :final monthName,
              :final year,
              :final offset,
              :final cells,
              :final todayHeader,
              :final dayOffset,
            ) =>
              ListView(
                padding: appScrollPadding(
                  context,
                  const EdgeInsets.all(AppSpacing.md),
                ),
                children: [
                  _TodayCard(todayHeader: loc.digits(todayHeader)),
                  _OffsetCard(dayOffset: dayOffset),
                  _MonthNavBar(monthName: monthName, year: year),
                  _MonthGrid(offset: offset, cells: cells),
                ],
              ),
          },
        ),
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.todayHeader});

  final String todayHeader;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(children: [Text(todayHeader, style: AppTheme.rowTitle)]),
      ),
    );
  }
}

class _OffsetCard extends StatelessWidget {
  const _OffsetCard({required this.dayOffset});

  final int dayOffset;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final cubit = context.read<HijriCubit>();
    final value = dayOffset > 0
        ? '+${loc.digits('$dayOffset')}'
        : loc.digits('$dayOffset');
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Row(
          children: [
            IconButton(
              tooltip: loc.hijriOffsetMinus,
              onPressed: dayOffset <= HijriService.minOffsetDays
                  ? null
                  : () => cubit.setOffset(dayOffset - 1),
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    loc.hijriOffsetTitle,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  Text(
                    loc.hijriOffsetValue(value),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: loc.hijriOffsetPlus,
              onPressed: dayOffset >= HijriService.maxOffsetDays
                  ? null
                  : () => cubit.setOffset(dayOffset + 1),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthNavBar extends StatelessWidget {
  const _MonthNavBar({required this.monthName, required this.year});

  final String monthName;
  final int year;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Row(
      children: [
        IconButton(
          tooltip: loc.nextMonth,
          icon: Icon(pagerChevronFor(next: true)),
          onPressed: () => context.read<HijriCubit>().next(),
        ),
        Expanded(
          child: Text(
            loc.hijriDate(monthName, loc.number(year)),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: AppType.bodyLarge,
            ),
          ),
        ),
        IconButton(
          tooltip: loc.jumpToToday,
          icon: const Icon(Icons.today),
          onPressed: () => context.read<HijriCubit>().jumpToToday(),
        ),
        IconButton(
          tooltip: loc.previousMonth,
          icon: Icon(pagerChevronFor(next: false)),
          onPressed: () => context.read<HijriCubit>().prev(),
        ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.offset, required this.cells});

  final int offset;
  final List<HijriCell> cells;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final loc = AppLocalizations.of(context);
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;
        final cellWidth = available < 24 ? 1.0 : (available - 24) / 7;
        return GridView.custom(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            mainAxisExtent: _cellExtent(context, loc, cellWidth),
          ),
          childrenDelegate: SliverChildListDelegate([
            for (var i = 0; i < offset; i++) const SizedBox.shrink(),
            for (final cell in cells) _DayCell(cell: cell),
          ]),
        );
      },
    );
  }

  // The old fixed aspect ratio derived cell height from width only, so at
  // large text scales the two scaled labels (which wrap in a narrow cell)
  // overflowed it. Measure the widest labels at the ambient text scale
  // and grow the cell to fit; at scale 1.0 the aspect height wins, which
  // keeps the normal design untouched.
  double _cellExtent(
    BuildContext context,
    AppLocalizations loc,
    double cellWidth,
  ) {
    final baseStyle = DefaultTextStyle.of(context).style;
    final dayStyle = baseStyle.merge(
      const TextStyle(fontSize: AppType.bodyLarge, fontWeight: FontWeight.w700),
    );
    final gregStyle = baseStyle.merge(const TextStyle(fontSize: AppType.micro));
    double measured(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: cellWidth);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final byText =
        measured(loc.number(30), dayStyle) +
        measured(loc.number(31), gregStyle) +
        8;
    final byAspect = cellWidth / 0.82;
    return byText > byAspect ? byText : byAspect;
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.cell});

  final HijriCell cell;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final label = loc.hijriCellSemantics(
      loc.number(cell.hDay),
      loc.number(cell.gDay),
    );
    return Semantics(
      label: cell.isToday ? '$label، ${loc.trackerDotToday}' : label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cell.isToday
              ? Theme.of(context).colorScheme.primaryContainer
              : Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.dayCell),
          border: cell.isToday
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: AppStrokes.emphasis,
                )
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              loc.number(cell.hDay),
              style: const TextStyle(
                fontSize: AppType.bodyLarge,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              loc.number(cell.gDay),
              style: TextStyle(
                fontSize: AppType.micro,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

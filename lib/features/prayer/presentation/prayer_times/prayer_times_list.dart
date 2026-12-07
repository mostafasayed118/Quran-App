part of 'prayer_times_screen.dart';

class _TimesList extends StatefulWidget {
  const _TimesList({required this.state, required this.city});

  final PrayerTimesReady state;
  final City city;

  @override
  State<_TimesList> createState() => _TimesListState();
}

class _TimesListState extends State<_TimesList>
    with ForegroundTicker<_TimesList> {
  @override
  void onTick() => context.read<PrayerTimesCubit>().refreshCountdown();

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final state = widget.state;
    final entries = state.entries;
    return ListView(
      padding: appScrollPadding(
        context,
        const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.md,
        ),
      ),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        _CityCard(city: widget.city),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.qibla),
              icon: const Icon(Icons.explore_outlined),
              label: Text(loc.qibla),
            ),
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.azkar),
              icon: const Icon(Icons.auto_stories_outlined),
              label: Text(loc.azkar),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        // One panel, hairline-separated rows: seven separate elevated cards
        // made the list look like seven independent facts and pushed the last
        // prayer off screen.
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                _PrayerRow(
                  entry: entries[i],
                  remaining: state.remaining,
                  loc: loc,
                  timezone: state.city?.timezone,
                ),
                if (i != entries.length - 1)
                  const Divider(height: 1, indent: 14, endIndent: 14),
              ],
            ],
          ),
        ),
        if (state.nextTomorrowName != null &&
            state.nextTomorrowTime != null) ...[
          const SizedBox(height: AppSpacing.md),
          _TomorrowNote(
            name: state.nextTomorrowName!,
            time: state.nextTomorrowTime!,
            remaining: state.nextTomorrowRemaining,
            timezone: state.city?.timezone,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        ForbiddenWindowsSection(
          entries: entries,
          timezone: state.city?.timezone,
        ),
      ],
    );
  }
}

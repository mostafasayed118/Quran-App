part of 'onboarding_screen.dart';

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

class _CityCard extends StatefulWidget {
  const _CityCard({required this.ready});

  final OnboardingReady ready;

  @override
  State<_CityCard> createState() => _CityCardState();
}

class _CityCardState extends State<_CityCard> {
  final TextEditingController _searchController = TextEditingController();
  List<City> _presets = const [];
  List<City> _results = const [];
  int _searchSeq = 0;

  @override
  void initState() {
    super.initState();
    _loadPresets();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPresets() async {
    final presets = await context.read<OnboardingCubit>().presetCities();
    if (!mounted) return;
    setState(() => _presets = presets);
  }

  Future<void> _onQueryChanged(String query) async {
    final seq = ++_searchSeq;
    if (query.trim().isEmpty) {
      setState(() => _results = const []);
      return;
    }
    final results = await context.read<OnboardingCubit>().searchCities(query);
    if (!mounted || seq != _searchSeq) return;
    setState(() => _results = results.take(5).toList());
  }

  Future<void> _select(City city) async {
    _searchController.clear();
    _searchSeq++;
    setState(() => _results = const []);
    await context.read<OnboardingCubit>().selectCity(city);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final cubit = context.read<OnboardingCubit>();
    final ready = widget.ready;
    final city = ready.city;
    final localeName = Localizations.localeOf(context).languageCode;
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
              if (_presets.isNotEmpty) ...[
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final preset in _presets)
                      ChoiceChip(
                        label: Text(cityDisplayName(preset, localeName)),
                        selected: city?.id == preset.id,
                        onSelected: (_) => _select(preset),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              TextField(
                controller: _searchController,
                onChanged: _onQueryChanged,
                decoration: InputDecoration(
                  hintText: loc.searchCity,
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
              if (_results.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                for (final result in _results)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(cityDisplayName(result, localeName)),
                    selected: city?.id == result.id,
                    onTap: () => _select(result),
                  ),
              ],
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
                            city.lat >= 0
                                ? loc.onboardingNorth
                                : loc.onboardingSouth,
                            loc.digits(city.lng.abs().toStringAsFixed(4)),
                            city.lng >= 0
                                ? loc.onboardingEast
                                : loc.onboardingWest,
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

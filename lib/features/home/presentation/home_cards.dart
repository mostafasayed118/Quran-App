part of 'home_screen.dart';

/// Disclosure chevron; Flutter mirrors it in RTL.
class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.chevron_right,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }
}

/// A 44 dp tinted circle that gives an icon a place to sit.
class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon, this.gold = false});

  final IconData icon;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tint = gold ? colors.secondary : colors.primary;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: AppColors.badgeTintAlpha),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: tint, size: AppIconSize.xl),
    );
  }
}

class _ContinueReadingCard extends StatelessWidget {
  const _ContinueReadingCard({required this.lastRead});

  final LastReadCard lastRead;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: () => context.push(
          quranReaderPath(surah: lastRead.surahId, ayah: lastRead.ayahNumber),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              const _IconBadge(icon: Icons.menu_book_rounded),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lastRead.surahName,
                      style: AppTheme.meQuranHead,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      loc.continueReadingAyah(loc.number(lastRead.ayahNumber)),
                      style: AppTheme.caption.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const _Chevron(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The next-prayer body: label, name, wall-clock time, city and countdown.
///
/// Extracted from the old card so [_TodayPanel] can place it inside one
/// surface with the continue-reading row.
class _PrayerBody extends StatelessWidget {
  const _PrayerBody({required this.prayer, this.timezone, this.cityNameEn});

  final NextPrayerCard prayer;
  final String? timezone;
  final String? cityNameEn;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const _IconBadge(icon: Icons.schedule, gold: true),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                loc.nextPrayer,
                style: AppTheme.caption.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
            const _Chevron(),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    prayer.name.label(loc),
                    style: AppTheme.heroTitle.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  // Time and city travel together so the block reads
                  // "name, at this time, in this place" at a glance.
                  Wrap(
                    spacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        formatHm(
                          cityWallClock(prayer.time, timezone),
                          arabicIndic: loc.usesArabicIndicDigits,
                        ),
                        style: AppTheme.caption.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Icon(
                        Icons.location_on_outlined,
                        size: AppIconSize.inline,
                        color: colors.onPrimaryContainer.withValues(
                          alpha: AppAlphas.metaInk,
                        ),
                      ),
                      Text(
                        loc.localeName == 'ar'
                            ? prayer.cityName
                            : (cityNameEn ?? prayer.cityName),
                        style: AppTheme.caption.copyWith(
                          color: colors.onPrimaryContainer.withValues(
                            alpha: AppAlphas.metaInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // The countdown is the one number that moves; it gets the
            // opposite side of the card so the eye can find it without
            // scanning. It only scales down when a 2.0 text scale would
            // otherwise break the row.
            Flexible(
              flex: 4,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: _LiveCountdown(target: prayer.time),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Counts down to [target] once a second, and only while the app is resumed.
///
/// Kept as its own widget so the tick rebuilds one text line instead of the
/// whole dashboard. The timer lives behind `LifecycleTicker`, so a dashboard
/// left open behind another app stops waking the CPU every second; the parent
/// cubit reloads the card when the prayer actually passes.
class _LiveCountdown extends StatelessWidget {
  const _LiveCountdown({required this.target});

  final DateTime target;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return LifecycleTicker(
      builder: (context, _) => Text(
        formatDurationHms(
          target.difference(DateTime.now()),
          arabicIndic: loc.usesArabicIndicDigits,
        ),
        style: AppTheme.heroValue.copyWith(color: colors.onPrimaryContainer),
        maxLines: 2,
      ),
    );
  }
}

class _NoCityCard extends StatelessWidget {
  const _NoCityCard();

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: () => HomeScreen._openCityPicker(context),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              const _IconBadge(icon: Icons.location_on_outlined, gold: true),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(loc.selectCity, style: AppTheme.cardTitle),
                    const SizedBox(height: 2),
                    Text(
                      loc.noCity,
                      style: AppTheme.caption.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const _Chevron(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The home's focal panel: what you were reading and the prayer that is
/// coming, on one surface with a hairline between them.
///
/// Two equal cards made the first screen read as a list of unrelated blocks.
/// One panel with an internal division gives the page a single anchor without
/// demoting either action — the editorial move the section headers already use.
class _TodayPanel extends StatelessWidget {
  const _TodayPanel({
    required this.lastRead,
    required this.prayer,
    this.timezone,
    this.cityNameEn,
  });

  final LastReadCard? lastRead;
  final NextPrayerCard prayer;
  final String? timezone;
  final String? cityNameEn;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final lastRead = this.lastRead;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.primaryContainer,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(
          color: colors.primary.withValues(alpha: AppAlphas.outlineFaint),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (lastRead != null) ...[
            InkWell(
              onTap: () => context.push(
                quranReaderPath(
                  surah: lastRead.surahId,
                  ayah: lastRead.ayahNumber,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: _ContinueRow(lastRead: lastRead),
              ),
            ),
            Divider(
              height: 1,
              thickness: 1,
              color: colors.onPrimaryContainer.withValues(
                alpha: AppAlphas.dividerOnTint,
              ),
            ),
          ],
          InkWell(
            onTap: () => context.push(
              AppRoutes.nextPrayerCountdown,
              extra: NextPrayerFocus(
                prayer: prayer.name,
                time: prayer.time,
                cityName: prayer.cityName,
                timezone: timezone,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: _PrayerBody(
                prayer: prayer,
                timezone: timezone,
                cityNameEn: cityNameEn,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The continue-reading line inside [_TodayPanel].
class _ContinueRow extends StatelessWidget {
  const _ContinueRow({required this.lastRead});

  final LastReadCard lastRead;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    const chevron = Icons.chevron_right;
    return Row(
      children: [
        const _IconBadge(icon: Icons.menu_book_rounded),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lastRead.surahName,
                style: AppTheme.meQuranHead.copyWith(
                  color: colors.onPrimaryContainer,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                loc.continueReadingAyah(loc.number(lastRead.ayahNumber)),
                style: AppTheme.caption.copyWith(
                  color: colors.onPrimaryContainer.withValues(
                    alpha: AppAlphas.secondaryInk,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Icon(
          chevron,
          color: colors.onPrimaryContainer.withValues(
            alpha: AppAlphas.iconMuted,
          ),
        ),
      ],
    );
  }
}

/// The dashboard's greeting block: Hijri date • city, the blessed-day
/// eyebrow, the greeting and a short line.
class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({required this.hijri, required this.cityName});

  final HijriToday? hijri;
  final String? cityName;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final today = hijri;
    final city = cityName;
    final date = today == null
        ? null
        : loc.homeHijriDate(
            loc.number(today.day),
            hijriMonthName(today.month, loc.localeName),
            loc.number(today.year),
          );
    final line = date == null ? null : [date, ?city].join(' • ');
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (line != null) ...[
            Text(
              line,
              style: AppTheme.caption.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          Text(
            loc.homeBlessedDay,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.secondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(loc.homeGreeting, style: AppTheme.displaySmall),
          const SizedBox(height: AppSpacing.xs),
          Text(loc.homeGreetingBody, style: AppTheme.mutedFootnote(context)),
        ],
      ),
    );
  }
}

/// The curated ayah for today, with a CTA into the installed tafsir sheet.
///
/// The text is the exact Uthmani string from the owner-approved list; the
/// card never composes or paraphrases scripture. The CTA hands the ayah to
/// the same sheet the reader opens, so an uninstalled pack shows the sheet's
/// install hint instead of a dead end.
class _DailyAyahCard extends StatelessWidget {
  const _DailyAyahCard({required this.ayah});

  final DailyAyah ayah;

  /// Shares the raw ayah text plus its deep link; the card's ornamentation is
  /// presentation only and never enters the shared text.
  Future<void> _share(BuildContext context) async {
    final loc = AppLocalizations.of(context);
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: loc.shareAyahText(
            ayah.text,
            webSurahUrl(ayah.surah, ayah.ayah),
          ),
        ),
      );
    } on Object catch (error, stackTrace) {
      appLog(
        'daily ayah share failed',
        name: 'quran_yahdi/home',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final surahName = loc.localeName == 'ar'
        ? ayah.surahNameAr
        : ayah.surahNameEn;
    return Card(
      key: const Key('home-daily-ayah'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_awesome,
                  color: colors.secondary,
                  size: AppIconSize.lg,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    loc.homeDailyAyahTitle,
                    style: AppTheme.cardTitle,
                  ),
                ),
                IconButton(
                  key: const Key('home-daily-ayah-share'),
                  tooltip: loc.homeDailyAyahShare,
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () => _share(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              loc.ornateBrackets(ayah.text),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: AppTheme.hafsAyah,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              loc.homeDailyAyahRef(surahName, loc.number(ayah.ayah)),
              textAlign: TextAlign.center,
              style: AppTheme.caption.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                key: const Key('home-daily-ayah-cta'),
                onPressed: () {
                  // The sheet route lives on the root navigator, above this
                  // scope, so capture the downloader here and pass it in.
                  final packDownloader = PackDownloaderScope.maybeOf(context);
                  unawaited(
                    showAppSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => AyahSheet(
                        surahId: ayah.surah,
                        surahName: surahName,
                        ayah: ayah.ayah,
                        downloader: packDownloader,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.menu_book_outlined),
                label: Text(loc.homeDailyAyahCta),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Today's six prayer/sunrise times, with the next one highlighted.
///
/// Each cell is one [RichText] with two styled lines: a single `Text` whose
/// plain string equals a prayer name would make the dashboard's existing
/// "next prayer" finder ambiguous.
class _PrayerTimesStrip extends StatelessWidget {
  const _PrayerTimesStrip({
    required this.prayers,
    required this.nextPrayer,
    required this.timezone,
  });

  final List<PrayerChoice> prayers;
  final NextPrayerCard? nextPrayer;
  final String? timezone;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Card(
      key: const Key('home-prayer-strip'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final prayer in prayers)
              _PrayerStripItem(
                name: prayer.name.label(loc),
                time: formatHm(
                  cityWallClock(prayer.time, timezone),
                  arabicIndic: loc.usesArabicIndicDigits,
                ),
                highlighted: prayer.name == nextPrayer?.name,
              ),
          ],
        ),
      ),
    );
  }
}

class _PrayerStripItem extends StatelessWidget {
  const _PrayerStripItem({
    required this.name,
    required this.time,
    required this.highlighted,
  });

  final String name;
  final String time;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return RichText(
      textAlign: TextAlign.center,
      textScaler: MediaQuery.textScalerOf(context),
      text: TextSpan(
        style: AppTheme.caption.copyWith(color: colors.onSurfaceVariant),
        children: [
          TextSpan(text: name),
          const TextSpan(text: '\n'),
          TextSpan(
            text: time,
            style: TextStyle(
              color: highlighted ? colors.primary : colors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

typedef _QuickLink = ({
  IconData icon,
  String title,
  String subtitle,
  String route,
});

/// The design's curated shortcuts. The full tile inventory stays below this
/// block, so every destination remains reachable.
class _QuickAccess extends StatelessWidget {
  const _QuickAccess();

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final links = <_QuickLink>[
      (
        icon: Icons.menu_book,
        title: loc.homeQuickSurahIndex,
        subtitle: loc.homeQuickSurahIndexHint(loc.number(114)),
        route: AppRoutes.quran,
      ),
      (
        icon: Icons.spa,
        title: loc.homeQuickAzkar,
        subtitle: loc.homeQuickAzkarHint,
        route: AppRoutes.azkar,
      ),
      (
        icon: Icons.explore,
        title: loc.homeQuickQibla,
        subtitle: loc.homeQuickQiblaHint,
        route: AppRoutes.qibla,
      ),
      (
        icon: Icons.history_edu,
        title: loc.homeQuickKhatma,
        subtitle: loc.homeQuickKhatmaHint,
        route: AppRoutes.worship,
      ),
    ];
    return Column(
      children: [
        for (var i = 0; i < links.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          _QuickLinkTile(link: links[i]),
        ],
      ],
    );
  }
}

class _QuickLinkTile extends StatelessWidget {
  const _QuickLinkTile({required this.link});

  final _QuickLink link;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: () => context.push(link.route),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              _IconBadge(icon: link.icon),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(link.title, style: AppTheme.cardTitle),
                    const SizedBox(height: 2),
                    Text(link.subtitle, style: AppTheme.mutedFootnote(context)),
                  ],
                ),
              ),
              const _Chevron(),
            ],
          ),
        ),
      ),
    );
  }
}

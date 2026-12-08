part of 'home_screen.dart';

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

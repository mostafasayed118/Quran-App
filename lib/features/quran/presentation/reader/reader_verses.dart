part of 'reader_screen.dart';

class _ReadyView extends StatelessWidget {
  const _ReadyView({required this.state});

  final ReaderReady state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // A long surah name at textScale 2.0 would ellipsize in a 360 dp bar;
        // scale it down instead so the full name stays readable.
        title: Semantics(
          header: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(state.surahName),
          ),
        ),
        actions: [ReaderActions(state: state)],
      ),
      body: ReaderView(state: state),
      bottomSheet: const MiniPlayerBar(),
    );
  }
}

class _VersesList extends StatefulWidget {
  const _VersesList({required this.state});

  final ReaderReady state;

  @override
  State<_VersesList> createState() => _VersesListState();
}

class _VersesListState extends State<_VersesList> {
  /// Hoisted to State: rebuilds (bookmark emissions) must not replace the
  /// controller mid-scroll, which re-applied initialScrollIndex.
  final ItemScrollController _controller = ItemScrollController();

  /// Tracks the first verse the reader can see, so the Home continue-reading
  /// card advances in the default verse mode as well as in mushaf mode.
  final ItemPositionsListener _positions = ItemPositionsListener.create();

  /// The list's start index, computed once per surah: scanning the surah on
  /// every build re-ran the scan on each rebuild.
  ///
  /// Item 0 is the surah intro (and the basmala), so a verse's list index is
  /// its ayah index plus one. A fresh open starts on the intro; a deep link
  /// starts on its verse.
  late final int _initialAyahIndex;
  late final int _initialListIndex;
  int? _lastReportedIndex;

  @override
  void initState() {
    super.initState();
    final state = widget.state;
    final anchor = state.currentAyahId;
    final index = anchor > 0
        ? state.ayahs.indexWhere((a) => a.id == anchor)
        : state.ayahs.indexWhere((a) => a.numberInSurah == state.initialAyah);
    _initialAyahIndex = index > 0 ? index : 0;
    // The intro is the entry point of a fresh open only. On a mode switch
    // (verses -> mushaf -> verses) the cubit has already moved
    // `currentAyahId` to the live anchor, so the list must start on that
    // ayah, not on the intro.
    final atFirstAyah =
        state.ayahs.isNotEmpty && state.ayahs.first.id == state.currentAyahId;
    _initialListIndex = (state.initialAyah > 0 || !atFirstAyah)
        ? _initialAyahIndex + 1
        : 0;
    _positions.itemPositions.addListener(_reportFirstVisible);
  }

  /// Which ayah has its action row open. One at a time: opening another closes
  /// the previous one, and tapping the open card again closes it. The row used
  /// to render on every verse, which spent roughly 40% of the reader's height
  /// on chrome (2026-11-13 UI audit, finding U-1).
  int? _openAyahId;

  void _toggleActions(int ayahId) {
    setState(() => _openAyahId = _openAyahId == ayahId ? null : ayahId);
  }

  @override
  void dispose() {
    _positions.itemPositions.removeListener(_reportFirstVisible);
    super.dispose();
  }

  void _reportFirstVisible() {
    if (!mounted) return;
    final visible = _positions.itemPositions.value
        .where((p) => p.itemTrailingEdge > 0 && p.itemLeadingEdge < 1)
        .toList();
    if (visible.isEmpty) return;
    visible.sort((a, b) => a.itemLeadingEdge.compareTo(b.itemLeadingEdge));
    final listIndex = visible.first.index;
    // Item 0 is the intro/basmala block, not an ayah. Seeing it first is the
    // legitimate fresh-open state, so consume the initial-report guard here;
    // otherwise the first scroll past it would still be treated as the
    // initial layout and be ignored.
    if (listIndex == 0) {
      _lastReportedIndex ??= _initialAyahIndex;
      return;
    }
    final index = listIndex - 1;
    if (index == _lastReportedIndex) return;
    final state = widget.state;
    if (index < 0 || index >= state.ayahs.length) return;
    final firstReport = _lastReportedIndex == null;
    // The initial load already saved the requested start. If the list's first
    // layout report is the top of the surah before the initial scroll is
    // applied, do not overwrite that marker with it.
    if (firstReport && index != _initialAyahIndex) return;
    _lastReportedIndex = index;
    unawaited(context.read<ReaderCubit>().onVisibleAyah(state.ayahs[index].id));
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReaderCubit>();
    final state = widget.state;
    final settings = context.watch<ReaderSettingsCubit>().state;
    return ScrollablePositionedList.builder(
      initialScrollIndex: _initialListIndex,
      itemScrollController: _controller,
      itemPositionsListener: _positions,
      padding: EdgeInsets.only(bottom: appBottomInset(context)),
      itemCount: state.ayahs.length + 1 + (state.virtue != null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == 0) return _SurahIntroHeader(state: state);
        if (index > state.ayahs.length) {
          return _SurahVirtueCard(
            virtue: state.virtue!,
            surahName: state.surahName,
          );
        }
        final ayah = state.ayahs[index - 1];
        // The bookmark flag is its own subscription: a bookmark toggle
        // rebuilds this card alone, not the verse list and not the Scaffold.
        return BlocSelector<ReaderCubit, ReaderState, bool>(
          selector: (s) =>
              s is ReaderReady && s.bookmarkedAyahIds.contains(ayah.id),
          builder: (context, bookmarked) => _AyahCard(
            ayah: ayah,
            surahName: state.surahName,
            bookmarked: bookmarked,
            fontScale: settings.fontScale,
            lineHeight: settings.lineHeight,
            actionsOpen: _openAyahId == ayah.id,
            onTap: () => _toggleActions(ayah.id),
            onToggle: () =>
                toggleAyahBookmark(context, cubit, ayah.id, bookmarked),
          ),
        );
      },
    );
  }
}

/// Item 0 of the verse list: the surah cartouche and the basmala.
///
/// The design (Q06) puts the surah intro above the basmala, both inside the
/// reading scroll. Keeping them in the list means they scroll away with the
/// verses; the mushaf pager keeps its own fixed basmala.
class _SurahIntroHeader extends StatelessWidget {
  const _SurahIntroHeader({required this.state});

  final ReaderReady state;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final revelation = state.revelationType.isEmpty
        ? null
        : (state.revelationType == 'madinah'
              ? loc.revelationMadinah
              : loc.revelationMakkah);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colors.primaryContainer.withValues(
                        alpha: AppAlphas.outlineFaint,
                      ),
                      colors.surfaceContainerLow,
                      colors.primaryContainer.withValues(
                        alpha: AppAlphas.chipTint,
                      ),
                    ],
                  ),
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(
                    color: colors.secondary.withValues(
                      alpha: AppAlphas.outlineFaint,
                    ),
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.md,
                ),
                child: Column(
                  children: [
                    if (revelation != null) ...[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const _GoldDot(),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            revelation,
                            style: TextStyle(
                              color: AppTheme.goldText(context),
                              fontSize: AppType.micro,
                              fontWeight: FontWeight.w700,
                              letterSpacing: AppType.badgeTracking,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          const _GoldDot(),
                        ],
                      ),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      loc.readerSurahTitle(state.surahName),
                      textAlign: TextAlign.center,
                      style: AppTheme.surahTitle.copyWith(
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        _IntroMeta(
                          icon: Icons.menu_book,
                          text: loc.readerAyahCountMeta(
                            loc.number(state.ayahCount),
                          ),
                        ),
                        Text('•', style: TextStyle(color: colors.outline)),
                        _IntroMeta(
                          icon: Icons.format_list_numbered,
                          text: loc.readerSurahOrderMeta(
                            loc.number(state.surahId),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (state.showBasmala)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              loc.basmala,
              style: TextStyle(
                fontFamily: QuranFonts.meQuran,
                fontSize: AppType.headline,
                color: AppTheme.goldText(context),
              ),
              textDirection: TextDirection.rtl,
            ),
          ),
      ],
    );
  }
}

class _GoldDot extends StatelessWidget {
  const _GoldDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondary,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _IntroMeta extends StatelessWidget {
  const _IntroMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: AppIconSize.inline, color: colors.secondary),
        const SizedBox(width: AppSpacing.xs),
        Text(
          text,
          style: AppTheme.caption.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// One verified hadith excerpt about this surah, shown after the last ayah.
///
/// The text is copied verbatim from Sahih al-Bukhari; the card never composes
/// or paraphrases religious content. It only exists when the surah has a
/// curated entry, so surahs without a verified source stay clean.
class _SurahVirtueCard extends StatelessWidget {
  const _SurahVirtueCard({required this.virtue, required this.surahName});

  final SurahVirtue virtue;
  final String surahName;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final narrator = loc.localeName == 'ar'
        ? virtue.narratorAr
        : virtue.narratorEn;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Card(
        key: const Key('reader-surah-virtue'),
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
                    size: AppIconSize.md,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      loc.readerVirtuesTitle(surahName),
                      style: AppTheme.cardTitle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                virtue.text,
                textDirection: TextDirection.rtl,
                style: AppTheme.bodyText.copyWith(
                  height: AppType.scriptureHeight,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                loc.readerVirtuesAttribution(
                  loc.number(virtue.hadith),
                  narrator,
                ),
                style: AppTheme.caption.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

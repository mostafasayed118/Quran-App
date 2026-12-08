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

class _AyahCard extends StatelessWidget {
  const _AyahCard({
    required this.ayah,
    required this.surahName,
    required this.bookmarked,
    required this.fontScale,
    required this.lineHeight,
    required this.actionsOpen,
    required this.onTap,
    required this.onToggle,
  });

  final Verse ayah;
  final String surahName;
  final bool bookmarked;
  final double fontScale;
  final double lineHeight;
  final bool actionsOpen;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: bookmarked ? colors.secondary : Theme.of(context).dividerColor,
          width: bookmarked ? 1.4 : 1,
        ),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          textDirection: TextDirection.rtl,
          children: [
            // With Unicode text the SelectionArea owns the long-press (that is
            // how a selection starts). Only the glyph fallback needs the
            // copy-on-long-press shortcut, because selection there is invalid.
            Builder(
              builder: (context) {
                final unicode = ayah.textUnicode;
                final text = ayah.displayText;
                final widget = Text(
                  text,
                  style: AppTheme.hafsAyah.copyWith(
                    fontSize: AppTheme.hafsAyah.fontSize! * fontScale,
                    height: lineHeight,
                  ),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                );
                if (unicode != null) return widget;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPress: () => copyAyahText(context, ayah),
                  child: widget,
                );
              },
            ),
            _AyahActions(
              ayah: ayah,
              surahName: surahName,
              bookmarked: bookmarked,
              open: actionsOpen,
              fontScale: fontScale,
              onToggle: onToggle,
            ),
          ],
        ),
      ),
    );
  }
}

class _AyahActions extends StatelessWidget {
  const _AyahActions({
    required this.ayah,
    required this.surahName,
    required this.bookmarked,
    required this.open,
    required this.fontScale,
    required this.onToggle,
  });

  final Verse ayah;
  final String surahName;
  final bool bookmarked;
  final bool open;

  /// The reader's own size setting; the number tracks the ayah text.
  final double fontScale;

  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    // A Wrap, not a Row: at fontScale 2.0 x textScaler 2.0 the badge and the
    // four 48 dp buttons cannot share 320 dp, so the buttons drop to a second
    // line and the card grows inside the scroll list. The badge never shrinks.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          loc.ornateBrackets(loc.number(ayah.numberInSurah)),
          style: AppTheme.ayahNumber.copyWith(
            fontSize: AppTheme.ayahNumber.fontSize! * fontScale,
            color: AppTheme.goldText(context),
          ),
          semanticsLabel: loc.ayahNumberLabel(loc.number(ayah.numberInSurah)),
        ),
        // Only the buttons collapse; the ayah number is part of reading and
        // stays visible (the 2.0 probe reads its semantics label).
        // No AnimatedSize here: its layout-driven animation can re-dirty
        // itself inside this Wrap and trips a RenderAnimatedSize assertion
        // when the row opens; an instant reveal keeps the reader stable.
        if (open)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: loc.ayahSheetTitle,
                icon: const Icon(Icons.menu_book_outlined),
                onPressed: () {
                  // The sheet route lives on the root navigator, above this
                  // scope, so capture the downloader here and pass it in.
                  final packDownloader = PackDownloaderScope.maybeOf(context);
                  unawaited(
                    showAppSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => AyahSheet(
                        surahId: ayah.surahId,
                        surahName: surahName,
                        ayah: ayah.numberInSurah,
                        downloader: packDownloader,
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: bookmarked ? loc.bookmarkRemove : loc.bookmarkSave,
                icon: Icon(
                  bookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: bookmarked ? colors.secondary : null,
                ),
                onPressed: onToggle,
              ),
              _CopyAyahButton(ayah: ayah),
              _ShareAyahButton(ayah: ayah, surahName: surahName),
            ],
          ),
      ],
    );
  }
}

/// Copies [ayah] as real Arabic and confirms it.
///
/// The mushaf renders `text_uthmani`, a private-use glyph encoding only the
/// bundled Hafs face understands; `text_imlaei` is the copyable, searchable
/// orthography. Shared by the copy button and the long-press on the verse.
Future<void> copyAyahText(BuildContext context, Verse ayah) async {
  final loc = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  await Clipboard.setData(ClipboardData(text: ayah.copyText));
  AppToast.showOn(messenger, loc.ayahCopied, tone: ToastTone.success);
}

/// Toggles the bookmark of [ayahId] and confirms what changed.
///
/// [bookmarked] is the state *before* the tap, so the copy names the change
/// that just happened. A failed write is surfaced instead of swallowed: the
/// star would otherwise stay unchanged with no explanation.
Future<void> toggleAyahBookmark(
  BuildContext context,
  ReaderCubit cubit,
  int ayahId,
  bool bookmarked,
) async {
  final loc = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final saved = await cubit.toggleBookmark(ayahId);
  if (!saved) {
    AppToast.showOn(messenger, loc.genericError, tone: ToastTone.error);
    return;
  }
  AppToast.showOn(
    messenger,
    bookmarked ? loc.bookmarkRemoved : loc.bookmarkSaved,
    tone: ToastTone.success,
  );
}

/// Copies the verse as real Arabic.
///
/// The rendered mushaf glyphs are a private-use encoding of `text_uthmani`,
/// so the clipboard must take `text_imlaei` (the same column the share action
/// and the bookmarks list use) or other apps receive boxes.
class _CopyAyahButton extends StatelessWidget {
  const _CopyAyahButton({required this.ayah});

  final Verse ayah;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return IconButton(
      tooltip: loc.copyAyah,
      icon: const Icon(Icons.copy_outlined),
      onPressed: () => copyAyahText(context, ayah),
    );
  }
}

class _ShareAyahButton extends StatelessWidget {
  const _ShareAyahButton({required this.ayah, required this.surahName});

  final Verse ayah;
  final String surahName;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return IconButton(
      tooltip: loc.shareAyah,
      icon: const Icon(Icons.share_outlined),
      onPressed: () =>
          showVerseShareSheet(context, ayah: ayah, surahName: surahName),
    );
  }
}

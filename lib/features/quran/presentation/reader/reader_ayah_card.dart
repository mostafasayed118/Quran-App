part of 'reader_screen.dart';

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

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_localizations_digits.dart';
import '../../../../core/theme/app_icon_size.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_strokes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/utils/format_bytes.dart';
import '../../../../core/utils/insets.dart';
import '../../../../core/widgets/app_content_frame.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/confirm_delete_dialog.dart';
import '../../../../core/widgets/error_pane.dart';
import '../../../../core/widgets/error_strip.dart';
import '../../../../core/widgets/loading_and_error_views.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/recitation_keys.dart';
import '../../domain/download_status.dart';
import '../../domain/reciter_info.dart';
import '../downloads/downloads_cubit.dart';
import '../downloads/downloads_state.dart';
import '../playback/mini_player_bar.dart';
import '../playback/playback_cubit.dart';
import 'reciter_surahs_cubit.dart';
import 'reciter_surahs_state.dart';

class ReciterSurahsScreen extends StatefulWidget {
  const ReciterSurahsScreen({super.key});

  @override
  State<ReciterSurahsScreen> createState() => _ReciterSurahsScreenState();
}

class _ReciterSurahsScreenState extends State<ReciterSurahsScreen> {
  bool _downloadedOnly = false;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: BlocBuilder<ReciterSurahsCubit, ReciterSurahsState>(
          builder: (context, state) => switch (state) {
            ReciterSurahsReady(:final row) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(row.reciterName, style: AppTheme.rowTitle),
                Text(row.moshafName, style: AppTheme.mutedFootnote(context)),
              ],
            ),
            _ => Text(loc.recitationsTitle),
          },
        ),
        actions: [
          BlocBuilder<ReciterSurahsCubit, ReciterSurahsState>(
            builder: (context, state) => switch (state) {
              ReciterSurahsReady(:final row, :final surahNumbers) => IconButton(
                tooltip: loc.downloadAllSurahs,
                icon: const Icon(Icons.download_for_offline_outlined),
                onPressed: () => _downloadAll(context, row.id, surahNumbers),
              ),
              _ => const SizedBox.shrink(),
            },
          ),
          BlocBuilder<ReciterSurahsCubit, ReciterSurahsState>(
            builder: (context, state) => IconButton(
              tooltip: loc.setAsDefaultReciter,
              icon: const Icon(Icons.star_border),
              // Disabled until a reciter row is actually loaded; acting on
              // Loading/Failed could only fail.
              onPressed: state is ReciterSurahsReady
                  ? () => _setDefault(context)
                  : null,
            ),
          ),
        ],
      ),
      body: AppContentFrame(
        child: BlocBuilder<ReciterSurahsCubit, ReciterSurahsState>(
          builder: (context, state) => switch (state) {
            ReciterSurahsLoading() => const LoadingView(),
            ReciterSurahsFailed() => errorPane(
              loc,
              onRetry: context.read<ReciterSurahsCubit>().start,
            ),
            ReciterSurahsReady(
              :final row,
              :final surahNumbers,
              :final names,
              :final previews,
            ) =>
              Column(
                children: [
                  BlocBuilder<DownloadsCubit, DownloadsState>(
                    buildWhen: (previous, current) =>
                        previous.outOfSpace != current.outOfSpace,
                    builder: (context, downloads) => downloads.outOfSpace
                        ? ErrorStrip(
                            loc.downloadsNoSpace,
                            icon: Icons.sd_storage_outlined,
                            onDismiss: context
                                .read<DownloadsCubit>()
                                .dismissOutOfSpace,
                          )
                        : const SizedBox.shrink(),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSpacing.md,
                      AppSpacing.xs,
                      AppSpacing.md,
                      0,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FilterChip(
                        label: Text(loc.downloadedOnly),
                        selected: _downloadedOnly,
                        onSelected: (selected) =>
                            setState(() => _downloadedOnly = selected),
                      ),
                    ),
                  ),
                  Expanded(
                    child: BlocSelector<DownloadsCubit, DownloadsState, String>(
                      selector: (state) => [
                        for (final n in surahNumbers)
                          if (state.items[downloadKey(row.id, n)]?.status ==
                              DownloadStatus.done)
                            '$n',
                      ].join(','),
                      builder: (context, doneKey) {
                        final done = doneKey.isEmpty
                            ? const <int>{}
                            : doneKey.split(',').map(int.parse).toSet();
                        final visible = _downloadedOnly
                            ? [
                                for (final n in surahNumbers)
                                  if (done.contains(n)) n,
                              ]
                            : surahNumbers;
                        if (visible.isEmpty) {
                          return Center(
                            child: Text(
                              _downloadedOnly
                                  ? loc.noDownloadedSurahs
                                  : loc.noResults,
                            ),
                          );
                        }
                        return ListView.builder(
                          padding: EdgeInsets.only(
                            bottom: appBottomInset(context),
                          ),
                          itemCount: visible.length,
                          itemBuilder: (context, i) {
                            final n = visible[i];
                            return _SurahDownloadRow(
                              reciter: row,
                              surahNumber: n,
                              name:
                                  names[n] ??
                                  loc.surahFallbackName(loc.number(n)),
                              teaser: previews[n],
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
          },
        ),
      ),
      bottomSheet: const MiniPlayerBar(),
    );
  }

  Future<void> _downloadAll(
    BuildContext context,
    String rowId,
    List<int> surahNumbers,
  ) async {
    final loc = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final count = await context.read<DownloadsCubit>().enqueueAll(
      rowId,
      surahNumbers,
    );
    if (!context.mounted) return;
    AppToast.showOn(
      messenger,
      count == 0
          ? loc.downloadAllNothing
          : loc.downloadAllQueued(loc.number(count)),
      tone: count == 0 ? ToastTone.info : ToastTone.success,
    );
  }

  Future<void> _setDefault(BuildContext context) async {
    final loc = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final saved = await context.read<ReciterSurahsCubit>().setAsDefault();
    AppToast.showOn(
      messenger,
      saved ? loc.defaultReciterSet : loc.genericError,
      tone: saved ? ToastTone.success : ToastTone.error,
    );
  }
}

class _SurahDownloadRow extends StatelessWidget {
  const _SurahDownloadRow({
    required this.reciter,
    required this.surahNumber,
    required this.name,
    this.teaser,
  });

  final ReciterInfo reciter;
  final int surahNumber;
  final String name;
  final String? teaser;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final teaserText = teaser;
    return ListTile(
      contentPadding: AppTheme.tileContentPadding,
      leading: _buildLeading(context, colors),
      title: Text(
        name,
        style: AppTheme.meQuranHead,
        textAlign: TextAlign.right,
        textDirection: TextDirection.rtl,
      ),
      subtitle: teaserText == null || teaserText.isEmpty
          ? null
          : Text(
              teaserText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: AppType.caption,
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.start,
              textDirection: TextDirection.rtl,
            ),
      // One surah's download item only: a progress tick for another surah
      // must not rebuild this row (or the 114-row list above it).
      trailing: BlocSelector<DownloadsCubit, DownloadsState, DownloadItem?>(
        selector: (state) => state.items[downloadKey(reciter.id, surahNumber)],
        builder: (context, item) => _buildTrailing(context, item, colors),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    DownloadsCubit cubit,
  ) async {
    final loc = AppLocalizations.of(context);
    final confirmed = await confirmDeleteDialog(
      context,
      title: loc.libraryDelete,
      body: name,
    );
    if (!confirmed || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final removed = await cubit.removeDone(reciter.id, surahNumber);
    AppToast.showOn(
      messenger,
      removed ? loc.downloadDeleted : loc.genericError,
      tone: removed ? ToastTone.success : ToastTone.error,
    );
  }

  Widget _buildLeading(BuildContext context, ColorScheme colors) {
    return IconButton(
      tooltip: AppLocalizations.of(context).playTooltip,
      icon: Icon(Icons.play_arrow, color: colors.primary),
      onPressed: () => context.read<PlaybackCubit>().playReciter(
        reciter,
        surahNumber,
        surahName: name,
      ),
    );
  }

  Widget _buildTrailing(
    BuildContext context,
    DownloadItem? download,
    ColorScheme colors,
  ) {
    final loc = AppLocalizations.of(context);
    final cubit = context.read<DownloadsCubit>();
    switch (download?.status) {
      case DownloadStatus.done:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(
                  color: colors.secondary,
                  width: AppStrokes.selection,
                ),
                borderRadius: BorderRadius.circular(AppRadius.selection),
              ),
              child: Icon(
                Icons.check,
                color: colors.secondary,
                size: AppIconSize.lg,
              ),
            ),
            IconButton(
              tooltip: AppLocalizations.of(context).libraryDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context, cubit),
            ),
          ],
        );
      case DownloadStatus.downloading:
        if (download == null) return const SizedBox.shrink();
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DownloadProgress(
              received: download.received,
              total: download.total,
            ),
            _CancelDownloadButton(
              onPressed: () => cubit.cancelDownload(reciter.id, surahNumber),
            ),
          ],
        );
      case DownloadStatus.failed:
        return IconButton(
          tooltip: loc.retry,
          color: colors.error,
          icon: const Icon(Icons.refresh),
          onPressed: () => cubit.enqueue(reciter.id, surahNumber),
        );
      case DownloadStatus.queued:
        return _CancelDownloadButton(
          onPressed: () => cubit.cancelDownload(reciter.id, surahNumber),
        );
      case null:
        return IconButton(
          tooltip: loc.downloadSurah,
          icon: const Icon(Icons.download),
          onPressed: () => cubit.enqueue(reciter.id, surahNumber),
        );
    }
  }
}

class _CancelDownloadButton extends StatelessWidget {
  const _CancelDownloadButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: AppLocalizations.of(context).cancel,
      icon: const Icon(Icons.close),
      onPressed: onPressed,
    );
  }
}

/// Compact in-flight progress for a surah row: one-line label over a thin
/// bar. The shared `DownloadProgressLabel` stacks an unbounded Text inside
/// ListTile's height-bound trailing slot, which overflows at textScale 2.0;
/// here the label ellipsizes and the bar keeps the truthful progress picture.
class _DownloadProgress extends StatelessWidget {
  const _DownloadProgress({required this.received, required this.total});

  final int received;
  final int total;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return SizedBox(
      width: 96,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            downloadProgressLabel(loc, received, total),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.mutedFootnote(context),
          ),
          const SizedBox(height: AppSpacing.xs),
          LinearProgressIndicator(
            value: total > 0 ? (received / total).clamp(0.0, 1.0) : null,
            minHeight: 3,
          ),
        ],
      ),
    );
  }
}

/// One-decimal MB label with Arabic-Indic digits (recitation surfaces).
/// A non-positive [total] means the server never declared a size: the
/// received amount renders alone.
@visibleForTesting
String downloadProgressLabel(AppLocalizations loc, int received, int total) {
  final receivedLabel = loc.digits(formatMegabytes(received));
  if (total <= 0) return loc.downloadProgressReceived(receivedLabel);
  return loc.downloadProgressOfTotal(
    receivedLabel,
    loc.digits(formatMegabytes(total)),
  );
}

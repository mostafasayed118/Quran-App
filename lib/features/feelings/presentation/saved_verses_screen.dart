import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:quran_yahdi/core/theme/app_spacing.dart';
import 'package:quran_yahdi/core/utils/arabic_date.dart';
import 'package:quran_yahdi/core/widgets/app_content_frame.dart';
import 'package:quran_yahdi/core/widgets/search_field.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

import 'feeling_label.dart';
import 'feelings_state.dart';
import 'saved_verses_cubit.dart';

/// Q46 — saved verses, searchable and ordered either newest-first or by
/// mushaf position.
class SavedVersesScreen extends StatefulWidget {
  const SavedVersesScreen({super.key});

  @override
  State<SavedVersesScreen> createState() => _SavedVersesScreenState();
}

class _SavedVersesScreenState extends State<SavedVersesScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static SavedVersesSort _sortOf(SavedVersesState state) =>
      state is SavedVersesReady ? state.sort : SavedVersesSort.newest;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final cubit = context.read<SavedVersesCubit>();
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.feelingsSavedButton),
        actions: [
          BlocBuilder<SavedVersesCubit, SavedVersesState>(
            buildWhen: (previous, next) => _sortOf(previous) != _sortOf(next),
            builder: (context, state) => PopupMenuButton<SavedVersesSort>(
              tooltip: loc.feelingsSort,
              icon: const Icon(Icons.sort),
              initialValue: _sortOf(state),
              onSelected: cubit.setSort,
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: SavedVersesSort.newest,
                  child: Text(loc.feelingsSortNewest),
                ),
                PopupMenuItem(
                  value: SavedVersesSort.mushaf,
                  child: Text(loc.feelingsSortSurah),
                ),
              ],
            ),
          ),
        ],
      ),
      body: AppContentFrame(
        child: BlocBuilder<SavedVersesCubit, SavedVersesState>(
          builder: (context, state) {
            if (state is SavedVersesLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            final ready = state as SavedVersesReady;
            if (ready.verses.isEmpty) {
              return Center(child: Text(loc.feelingsEmpty));
            }
            final rows = cubit.visibleRows(loc);
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    0,
                  ),
                  child: SearchField(
                    controller: _search,
                    hint: loc.feelingsSearchHint,
                    onChanged: cubit.setQuery,
                  ),
                ),
                Expanded(
                  child: rows.isEmpty
                      ? Center(child: Text(loc.noResults))
                      : ListView.builder(
                          itemCount: rows.length,
                          itemBuilder: (context, index) {
                            final row = rows[index];
                            final name = feelingLabel(
                              loc,
                              row.verse.feeling.value,
                            );
                            final ref = row.ref;
                            final label = ref == null
                                ? name
                                : '$name · ${ref.surahId}:${ref.numberInSurah}';
                            return ListTile(
                              title: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                formatArabicDate(row.verse.createdAt),
                              ),
                              trailing: IconButton(
                                tooltip: loc.feelingsDelete,
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => context
                                    .read<SavedVersesCubit>()
                                    .delete(row.verse.id),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

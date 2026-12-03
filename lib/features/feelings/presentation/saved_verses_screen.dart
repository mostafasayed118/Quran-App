import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:quran_yahdi/core/domain/ayah_ref.dart';
import 'package:quran_yahdi/core/l10n/app_localizations_digits.dart';
import 'package:quran_yahdi/core/theme/app_spacing.dart';
import 'package:quran_yahdi/core/utils/arabic_date.dart';
import 'package:quran_yahdi/core/utils/arabic_search.dart';
import 'package:quran_yahdi/core/widgets/app_content_frame.dart';
import 'package:quran_yahdi/core/widgets/search_field.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

import '../domain/saved_feeling_verse.dart';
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

enum _SavedSort { newest, mushaf }

class _SavedVersesScreenState extends State<SavedVersesScreen> {
  final _search = TextEditingController();
  String _query = '';
  _SavedSort _sort = _SavedSort.newest;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.feelingsSavedButton),
        actions: [
          PopupMenuButton<_SavedSort>(
            tooltip: loc.feelingsSort,
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (value) => setState(() => _sort = value),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _SavedSort.newest,
                child: Text(loc.feelingsSortNewest),
              ),
              PopupMenuItem(
                value: _SavedSort.mushaf,
                child: Text(loc.feelingsSortSurah),
              ),
            ],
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
            final rows = _visibleRows(ready.verses, ready.refs, loc);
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
                    onChanged: (value) => setState(() => _query = value),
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

  /// The rows the current query and sort order select.
  ///
  /// Searching is local: the saved list is already fully loaded, so the
  /// field filters what the state holds instead of re-querying the DB.
  /// A query matches the feeling name, the surah:ayah reference (in either
  /// digit set) and the resolved Uthmani text.
  List<({SavedFeelingVerse verse, AyahRef? ref})> _visibleRows(
    List<SavedFeelingVerse> verses,
    Map<int, AyahRef> refs,
    AppLocalizations loc,
  ) {
    final prepared = prepareQuery(_query);
    final rows = <({SavedFeelingVerse verse, AyahRef? ref})>[
      for (final verse in verses) (verse: verse, ref: refs[verse.ayahId]),
    ];
    final visible = prepared.isEmpty
        ? rows
        : [
            for (final row in rows)
              if (_matches(row, prepared, loc)) row,
          ];
    if (_sort == _SavedSort.newest) return visible;

    final ordered = [for (var i = 0; i < visible.length; i++) (i, visible[i])];
    ordered.sort((a, b) {
      final refA = a.$2.ref;
      final refB = b.$2.ref;
      if (refA == null || refB == null) {
        // Unresolved rows keep their relative order, after the resolved ones.
        if (refA != refB) return refA == null ? 1 : -1;
        return a.$1 - b.$1;
      }
      final bySurah = refA.surahId.compareTo(refB.surahId);
      if (bySurah != 0) return bySurah;
      final byAyah = refA.numberInSurah.compareTo(refB.numberInSurah);
      if (byAyah != 0) return byAyah;
      return a.$1 - b.$1;
    });
    return [for (final entry in ordered) entry.$2];
  }

  bool _matches(
    ({SavedFeelingVerse verse, AyahRef? ref}) row,
    String prepared,
    AppLocalizations loc,
  ) {
    final buffer = StringBuffer(
      normalizeArabic(feelingLabel(loc, row.verse.feeling.value)).toLowerCase(),
    );
    final ref = row.ref;
    if (ref != null) {
      buffer
        ..write(' ')
        ..write(normalizeArabic(ref.textUthmani).toLowerCase())
        ..write(' ${ref.surahId}:${ref.numberInSurah}')
        ..write(' ${loc.number(ref.surahId)}:${loc.number(ref.numberInSurah)}');
    }
    return matchesPrepared(buffer.toString(), prepared);
  }
}

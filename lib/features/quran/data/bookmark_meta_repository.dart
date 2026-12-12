import 'dart:convert';

import '../../../core/db/app_database.dart';
import '../../../core/db/settings_store.dart';
import '../../../core/utils/app_log.dart';
import 'bookmark_meta.dart';

/// Stores bookmark folders and notes as one JSON object in the settings table.
///
/// The data is small (one entry per annotated bookmark), so a settings row is
/// simpler than a schema bump and keeps the bookmark table untouched.
class BookmarkMetaRepository implements BookmarkMetaSource {
  /// Creates the repository over [db].
  BookmarkMetaRepository(this._db);

  /// The settings key; exported by the backup whitelist.
  static const key = 'bookmark_meta_v1';

  final AppDatabase _db;

  late final SettingsStore _settings = SettingsStore(_db);

  /// Tail of the write chain: [save] and [removeEntry] are both
  /// read-modify-writes over ONE JSON document shared by the meta cubit and
  /// the unbookmark cleanup, so they must run in order or a later whole-map
  /// write can resurrect a removed entry (same pattern as
  /// AzkarSavedStateRepository).
  Future<void> _writeQueue = Future<void>.value();

  @override
  Future<Map<int, BookmarkMetaEntry>> load() async =>
      _decode(await _settings.read(key));

  @override
  Future<void> save(Map<int, BookmarkMetaEntry> entries) =>
      _enqueue(() => _persist(normalize(entries)));

  /// Drops [ayahId]'s entry inside the write chain, so the read reads the
  /// result of every earlier queued write.
  Future<void> removeEntry(int ayahId) => _enqueue(() async {
    final entries = _decode(await _settings.read(key));
    if (entries.remove(ayahId) == null) return;
    await _persist(entries);
  });

  Future<void> _enqueue(Future<void> Function() action) {
    final previous = _writeQueue;
    final run = () async {
      try {
        await previous;
      } on Object {
        // A failed earlier write must not block this one.
      }
      await action();
    }();
    _writeQueue = run;
    return run;
  }

  Future<void> _persist(Map<int, BookmarkMetaEntry> entries) =>
      _settings.write(
        key,
        jsonEncode(<String, dynamic>{
          for (final entry in entries.entries)
            '${entry.key}': entry.value.toJson(),
        }),
      );

  /// Trims every entry and drops entries with no folder and no note.
  static Map<int, BookmarkMetaEntry> normalize(
    Map<int, BookmarkMetaEntry> entries,
  ) {
    final result = <int, BookmarkMetaEntry>{};
    for (final entry in entries.entries) {
      final normalized = entry.value.normalized();
      if (!normalized.isEmpty) result[entry.key] = normalized;
    }
    return result;
  }

  static Map<int, BookmarkMetaEntry> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return const <int, BookmarkMetaEntry>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const <int, BookmarkMetaEntry>{};
      final result = <int, BookmarkMetaEntry>{};
      for (final entry in decoded.entries) {
        final key = int.tryParse('${entry.key}');
        final value = entry.value;
        if (key == null || value is! Map) continue;
        final meta = BookmarkMetaEntry.fromJson(
          value.map((key, value) => MapEntry('$key', value)),
        );
        if (!meta.isEmpty) result[key] = meta;
      }
      return normalize(result);
    } on Object catch (error, stackTrace) {
      appLog(
        'bookmark meta decode failed, defaulting to empty',
        name: 'quran_yahdi/bookmarks',
        error: error.runtimeType,
        stackTrace: stackTrace,
      );
      return const <int, BookmarkMetaEntry>{};
    }
  }
}

import 'dart:convert';

import '../../../core/db/app_database.dart';
import '../../../core/db/settings_store.dart';
import '../../../core/utils/app_log.dart';
import 'hadith_personal.dart';

/// Stores the hadith bookmarks as one JSON object in the settings table.
class HadithBookmarkRepository implements HadithBookmarkSource {
  /// Creates the repository over [db].
  HadithBookmarkRepository(this._db);

  /// The settings key; exported by the backup whitelist.
  static const key = 'hadith_bookmarks_v1';

  final AppDatabase _db;

  late final SettingsStore _settings = SettingsStore(_db);

  /// Tail of the save chain: a save is a read-modify-write over ONE JSON
  /// document, so overlapping saves must run in order or the second one
  /// drops the first pack's update (same pattern as
  /// AzkarSavedStateRepository).
  Future<void> _writeQueue = Future<void>.value();

  @override
  Future<Set<int>> load(String packId) async {
    final all = await _readAll();
    return all[packId] ?? const <int>{};
  }

  @override
  Future<void> save(String packId, Set<int> numbers) {
    final previous = _writeQueue;
    final run = () async {
      try {
        await previous;
      } on Object {
        // A failed earlier write must not block this one.
      }
      final all = await _readAll();
      if (numbers.isEmpty) {
        all.remove(packId);
      } else {
        all[packId] = numbers;
      }
      await _writeAll(all);
    }();
    _writeQueue = run;
    return run;
  }

  Future<Map<String, Set<int>>> _readAll() async {
    final raw = await _settings.read(key);
    if (raw == null || raw.isEmpty) return <String, Set<int>>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return <String, Set<int>>{};
      final result = <String, Set<int>>{};
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is! List) continue;
        final numbers = <int>{
          for (final number in value)
            if (number is int && number >= 0) number,
        };
        if (numbers.isNotEmpty) result['${entry.key}'] = numbers;
      }
      return result;
    } on Object catch (error, stackTrace) {
      appLog(
        'hadith bookmarks decode failed, defaulting to empty',
        name: 'quran_yahdi/library',
        error: error.runtimeType,
        stackTrace: stackTrace,
      );
      return <String, Set<int>>{};
    }
  }

  Future<void> _writeAll(Map<String, Set<int>> all) => _settings.write(
    key,
    jsonEncode(<String, dynamic>{
      for (final entry in all.entries)
        entry.key: (entry.value.toList()..sort()),
    }),
  );
}

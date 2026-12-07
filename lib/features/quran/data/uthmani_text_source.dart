import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:quran_yahdi/core/domain/verse_text_source.dart';
import 'package:quran_yahdi/core/utils/app_log.dart';

/// The quran feature's view of the cross-feature text port.
///
/// Adds no members: every implementation already provides [forSurah] and
/// [forAyah], so the frozen test doubles keep compiling after the interface
/// moved to `core/domain`.
///
/// Why the text is not in the database: `text_uthmani` is a private-use glyph
/// encoding only the bundled Hafs face can draw, so copying it produces
/// garbage elsewhere. The Unicode text ships as per-surah assets instead, and
/// no database migration or user-data risk is involved.
abstract interface class UthmaniTextSource implements VerseTextSource {}

/// Loads the per-surah JSON assets, caching each surah after the first read.
class AssetUthmaniTextSource implements UthmaniTextSource {
  AssetUthmaniTextSource(this._bundle);

  final AssetBundle _bundle;
  final Map<int, Map<int, String>> _cache = <int, Map<int, String>>{};

  @override
  Future<String?> forAyah(int surahId, int ayah) async {
    final texts = await forSurah(surahId);
    return texts[ayah];
  }

  @override
  Future<Map<int, String>> forSurah(int surahId) async {
    final cached = _cache[surahId];
    if (cached != null) return cached;
    try {
      final raw = await _bundle.loadString(
        'assets/quran/uthmani/$surahId.json',
      );
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final map = <int, String>{
        for (final entry in decoded.entries)
          int.parse(entry.key): entry.value as String,
      };
      _cache[surahId] = map;
      return map;
    } on Object catch (error, stackTrace) {
      // A missing/corrupt asset must not break the reader: it falls back to
      // the glyph column and simply loses selection for that surah.
      appLog(
        'uthmani asset unavailable for surah $surahId',
        name: 'quran_yahdi/uthmani',
        error: error,
        stackTrace: stackTrace,
      );
      return const <int, String>{};
    }
  }
}

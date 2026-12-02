import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/daily_ayah.dart';
import 'app_log.dart';

/// Loads the owner-approved daily ayah list from the bundled JSON.
///
/// The list is read once and cached. A missing/corrupt asset degrades to an
/// empty list, so the dashboard simply hides the card.
class AssetDailyAyahSource implements DailyAyahSource {
  /// Creates the source; tests may pass a fake [bundle].
  AssetDailyAyahSource({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  /// The bundled list path.
  static const assetPath = 'assets/data/daily_ayat.json';

  final AssetBundle _bundle;
  List<DailyAyah>? _cache;

  @override
  Future<DailyAyah?> forDate(DateTime day) async {
    final list = await _load();
    if (list.isEmpty) return null;
    final start = DateTime.utc(day.year, 1, 1);
    final current = DateTime.utc(day.year, day.month, day.day);
    final dayOfYear = current.difference(start).inDays + 1;
    return list[(dayOfYear - 1) % list.length];
  }

  Future<List<DailyAyah>> _load() async {
    final cached = _cache;
    if (cached != null) return cached;
    try {
      final raw = await _bundle.loadString(assetPath);
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return _cache = const [];
      final entries = decoded['ayat'];
      if (entries is! List) return _cache = const [];
      final parsed = <DailyAyah>[];
      for (final entry in entries) {
        if (entry is! Map) continue;
        final surah = entry['surah'];
        final ayah = entry['ayah'];
        final nameAr = entry['surahNameAr'];
        final nameEn = entry['surahNameEn'];
        final text = entry['text'];
        if (surah is! num ||
            ayah is! num ||
            nameAr is! String ||
            nameEn is! String ||
            text is! String ||
            text.isEmpty) {
          continue;
        }
        parsed.add(
          DailyAyah(
            surah: surah.toInt(),
            ayah: ayah.toInt(),
            surahNameAr: nameAr,
            surahNameEn: nameEn,
            text: text,
          ),
        );
      }
      return _cache = List<DailyAyah>.unmodifiable(parsed);
    } on Object catch (error, stackTrace) {
      appLog(
        'daily ayah list unavailable',
        name: 'quran_yahdi/home',
        error: error,
        stackTrace: stackTrace,
      );
      return _cache = const [];
    }
  }
}

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/utils/surah_virtue_source.dart';

/// Serves the virtue JSON through the [AssetBundle] seam.
class _JsonBundle extends CachingAssetBundle {
  _JsonBundle(this.body);

  final String body;

  @override
  Future<ByteData> load(String key) async {
    if (key != AssetSurahVirtueSource.assetPath) {
      throw StateError('unexpected asset "$key"');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(body)));
  }
}

class _ThrowingBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    throw StateError('asset "$key" is not bundled');
  }
}

Map<String, Object?> _entry({
  required int surah,
  required int hadith,
  String text = 'نص الحديث',
}) => {
  'surah': surah,
  'hadith': hadith,
  'narratorAr': 'أبي مسعود الأنصاري',
  'narratorEn': 'Abu Masud al-Ansari',
  'text': text,
};

String _doc(List<Map<String, Object?>> rows) =>
    jsonEncode({'version': 1, 'source': 'Sahih al-Bukhari', 'virtues': rows});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('returns the curated virtue for its surah only', () async {
    final source = AssetSurahVirtueSource(
      bundle: _JsonBundle(
        _doc([_entry(surah: 2, hadith: 5009), _entry(surah: 18, hadith: 5011)]),
      ),
    );

    expect((await source.forSurah(2))?.hadith, 5009);
    expect((await source.forSurah(18))?.hadith, 5011);
    expect(await source.forSurah(3), isNull);
  });

  test('skips rows without a usable text or reference', () async {
    final source = AssetSurahVirtueSource(
      bundle: _JsonBundle(
        _doc([
          _entry(surah: 2, hadith: 5009),
          _entry(surah: 3, hadith: 0, text: ''),
        ]),
      ),
    );

    expect((await source.forSurah(2))?.hadith, 5009);
    expect(await source.forSurah(3), isNull);
  });

  test('a missing list hides the card instead of throwing', () async {
    final source = AssetSurahVirtueSource(bundle: _ThrowingBundle());

    expect(await source.forSurah(1), isNull);
  });

  test('the shipped list carries the six verified excerpts', () async {
    final source = AssetSurahVirtueSource();

    final surahs = [1, 2, 18, 112, 113, 114];
    final hadiths = <int, int>{};
    for (final surah in surahs) {
      final virtue = await source.forSurah(surah);
      expect(virtue, isNotNull, reason: 'surah $surah has a curated virtue');
      hadiths[surah] = virtue!.hadith;
      expect(virtue.text, isNotEmpty);
      expect(virtue.narratorAr, isNotEmpty);
    }

    expect(hadiths, {
      1: 5006,
      2: 5009,
      18: 5011,
      112: 5013,
      113: 5017,
      114: 5017,
    });
    expect(await source.forSurah(3), isNull);
  });
}

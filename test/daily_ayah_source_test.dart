import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/utils/daily_ayah_source.dart';

/// Serves the daily-ayah JSON through the [AssetBundle] seam.
class _JsonBundle extends CachingAssetBundle {
  _JsonBundle(this.body);

  final String body;

  @override
  Future<ByteData> load(String key) async {
    if (key != AssetDailyAyahSource.assetPath) {
      throw StateError('unexpected asset "$key"');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(body)));
  }
}

Map<String, Object?> _entry({
  required int surah,
  required int ayah,
  required String text,
}) => {
  'surah': surah,
  'ayah': ayah,
  'surahNameAr': 'البقرة',
  'surahNameEn': 'Al-Baqarah',
  'text': text,
};

String _doc(List<Map<String, Object?>> rows) =>
    jsonEncode({'version': 1, 'ayat': rows});

void main() {
  test('rotates deterministically through the approved list', () async {
    final source = AssetDailyAyahSource(
      bundle: _JsonBundle(
        _doc([
          _entry(surah: 2, ayah: 45, text: 'الأولى'),
          _entry(surah: 3, ayah: 8, text: 'الثانية'),
        ]),
      ),
    );

    final first = await source.forDate(DateTime(2026, 1, 1));
    final second = await source.forDate(DateTime(2026, 1, 2));
    final third = await source.forDate(DateTime(2026, 1, 3));
    final firstAgain = await source.forDate(DateTime(2026, 1, 1));

    expect(first?.ayah, 45);
    expect(second?.ayah, 8);
    expect(third?.ayah, 45);
    expect(firstAgain?.ayah, 45);
  });

  test('skips rows without a usable reference or text', () async {
    final source = AssetDailyAyahSource(
      bundle: _JsonBundle(
        _doc([
          _entry(surah: 2, ayah: 45, text: 'نص صالح'),
          {
            'surah': 2,
            'ayah': 152,
            'surahNameAr': 'البقرة',
            'surahNameEn': 'Al-Baqarah',
            'text': '',
          },
        ]),
      ),
    );

    final ayah = await source.forDate(DateTime(2026, 2, 1));

    expect(ayah?.ayah, 45);
    expect(ayah?.text, 'نص صالح');
  });

  test('a missing list hides the card instead of throwing', () async {
    final source = AssetDailyAyahSource(bundle: _ThrowingBundle());

    expect(await source.forDate(DateTime(2026, 1, 1)), isNull);
  });
}

class _ThrowingBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    throw StateError('asset "$key" is not bundled');
  }
}

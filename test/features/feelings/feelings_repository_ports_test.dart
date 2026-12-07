// F16 (2026-12-07 audit): the feelings feature imported the quran feature's
// data layer directly, bypassing the core ports written for exactly this.
// The repository must resolve a verse through core/domain abstractions only.
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/domain/ayah_position_lookup.dart';
import 'package:quran_yahdi/core/domain/ayah_ref.dart';
import 'package:quran_yahdi/core/domain/verse_text_source.dart';
import 'package:quran_yahdi/features/feelings/data/feelings_repository.dart';
import 'package:quran_yahdi/features/feelings/domain/feeling.dart';

import '../../support/test_db.dart';

class _Text implements VerseTextSource {
  @override
  Future<Map<int, String>> forSurah(int surahId) async => const {1: 'text'};

  @override
  Future<String?> forAyah(int surahId, int ayah) async => 'text';
}

class _Lookup implements AyahPositionLookup {
  @override
  Future<SurahRef?> surahRefFor(int surahId) async =>
      const SurahRef(nameAr: 'الفاتحة', nameEn: 'Al-Fatihah');

  @override
  Future<AyahRef?> ayahRefAt(int surahId, int numberInSurah) async =>
      const AyahRef(
        surahId: 1,
        numberInSurah: 1,
        textUthmani: 'text',
        juz: 1,
        id: 7,
      );
}

void main() {
  test('a verse resolves through the core ports alone', () async {
    final repo = FeelingsRepository(newTestDb(), _Text(), _Lookup());

    final view = await repo.load(
      FeelingKey.qalaq,
      FeelingsCatalog.qalaq.verses.first,
    );

    expect(view.fullText, 'text');
    expect(view.surahName, 'الفاتحة');
    expect(view.surahNameEn, 'Al-Fatihah');
    expect(view.juz, 1);
    expect(view.ayahId, 7);
  });
}

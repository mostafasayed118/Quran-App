import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/features/library/data/library_catalog.dart';
import 'package:quran_yahdi/features/library/domain/library_pack.dart';

// P-022: one policy row per kind drives validation, integrity gaps and the
// delivery/sniff shapes. These tests pin the policy table itself.
void main() {
  test('each kind has exactly its documented policy row', () {
    final tafsir = LibraryPackKind.tafsir.policy;
    expect(tafsir.supportsPerSurahDelivery, isTrue);
    expect(tafsir.topLevelListKey, 'tafsirs');
    expect(tafsir.primesAyahReadCache, isTrue);
    expect(tafsir.isHadith, isFalse);

    final translation = LibraryPackKind.translation.policy;
    expect(translation.supportsPerSurahDelivery, isFalse);
    expect(translation.topLevelListKey, 'quran');
    expect(translation.primesAyahReadCache, isTrue);
    expect(translation.isHadith, isFalse);

    final hadith = LibraryPackKind.hadith.policy;
    expect(hadith.supportsPerSurahDelivery, isFalse);
    expect(hadith.topLevelListKey, 'hadiths');
    expect(hadith.primesAyahReadCache, isFalse);
    expect(hadith.isHadith, isTrue);

    final labels = {
      for (final kind in LibraryPackKind.values) kind.policy.tabLabelKey,
    };
    expect(labels, hasLength(3));
  });

  Map<String, dynamic> entry(String kind, {String? sha256}) => {
    'id': 'test-$kind',
    'kind': kind,
    'language': 'ar',
    'titleAr': 'عنوان',
    'titleEn': 'Title',
    'version': '1',
    'approxSizeMb': 1,
    if (kind == 'tafsir') ...{
      'urlTemplate': 'https://x.example/{n}.json',
      'fileCount': 2,
    },
    if (kind != 'tafsir') 'sourceUrl': 'https://x.example/pack.json',
    if (sha256 != null) 'sha256': sha256,
    if (kind == 'tafsir' && sha256 != null) 'sha256PerSurah': [sha256, sha256],
  };

  const hash =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

  test('validation follows the policy per kind', () {
    expect(() => LibraryPackInfo.fromJson(entry('tafsir')), returnsNormally);
    expect(
      () => LibraryPackInfo.fromJson(entry('translation')),
      returnsNormally,
    );
    expect(() => LibraryPackInfo.fromJson(entry('hadith')), returnsNormally);

    final translationNoUrl = entry('translation')..remove('sourceUrl');
    expect(
      () => LibraryPackInfo.fromJson(translationNoUrl),
      throwsFormatException,
    );
    final tafsirNoShape = entry('tafsir')
      ..remove('urlTemplate')
      ..remove('fileCount');
    expect(
      () => LibraryPackInfo.fromJson(tafsirNoShape),
      throwsFormatException,
    );
  });

  test('integrity gap follows the policy per kind', () {
    expect(
      catalogIntegrityGap(LibraryPackInfo.fromJson(entry('tafsir'))),
      contains('sha256PerSurah'),
    );
    expect(
      catalogIntegrityGap(
        LibraryPackInfo.fromJson(entry('tafsir', sha256: hash)),
      ),
      isNull,
    );
    expect(
      catalogIntegrityGap(LibraryPackInfo.fromJson(entry('translation'))),
      'requires a sha256 hash',
    );
    expect(
      catalogIntegrityGap(
        LibraryPackInfo.fromJson(entry('hadith', sha256: hash)),
      ),
      isNull,
    );
  });
}

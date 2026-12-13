import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/library/data/library_catalog.dart';
import 'package:quran_yahdi/features/library/data/pack_downloader.dart';

import 'support/fake_cdn.dart';
import 'support/test_db.dart';

typedef _Reply = ({int status, String body});

_Reply _ok(String body) => (status: 200, body: body);

Matcher _packFailure(String needle) =>
    isA<PackFailure>().having((e) => e.message, 'message', contains(needle));

void main() {
  late AppDatabase db;
  late Directory tempRoot;
  late FakeCdn adapter;
  late PackDownloader downloader;

  setUp(() async {
    db = newTestDb();
    tempRoot = await Directory.systemTemp.createTemp('qy_pack_failures');
    adapter = FakeCdn();
  });

  tearDown(() async {
    await tempRoot.delete(recursive: true);
  });

  Future<void> serve([
    Future<_Reply> Function(RequestOptions request)? handler,
    Future<dynamic> Function(String path)? fileDecoder,
  ]) async {
    adapter.handler = handler;
    downloader = PackDownloader(
      db,
      dio: Dio()..httpClientAdapter = adapter,
      libraryRootResolver: () async => tempRoot,
      fileDecoder: fileDecoder,
    );
  }

  LibraryPackInfo tafsirPack({
    String id = 'tf1',
    int? fileCount = 1,
    List<String>? sha256PerSurah,
  }) => LibraryPackInfo(
    id: id,
    kind: LibraryPackKind.tafsir,
    language: 'ar',
    titleAr: 'تفسير',
    titleEn: 'Tafsir',
    urlTemplate: 'https://cdn.jsdelivr.net/library/tafsir/$id/{n}.json',
    fileCount: fileCount,
    sha256PerSurah: sha256PerSurah,
    approxSizeMb: 0.001,
    version: '1',
  );

  LibraryPackInfo translationPack({String id = 'tp9', String version = '1'}) =>
      LibraryPackInfo(
        id: id,
        kind: LibraryPackKind.translation,
        language: 'ar',
        titleAr: 'ترجمة',
        titleEn: 'Translation',
        sourceUrl: 'https://cdn.jsdelivr.net/library/translation/$id.json',
        approxSizeMb: 0.001,
        version: version,
      );

  const hadithBody =
      '{"hadiths":[{"hadithnumber":1,"text":"one"},'
      '{"hadithnumber":2,"text":"two"},{"hadithnumber":3,"text":"three"}]}';

  LibraryPackInfo hadithPack({String id = 'hm9'}) => LibraryPackInfo(
    id: id,
    kind: LibraryPackKind.hadith,
    language: 'en',
    titleAr: 'حديث',
    titleEn: 'Hadith',
    sourceUrl: 'https://cdn.jsdelivr.net/library/hadith/$id.json',
    approxSizeMb: 0.001,
    version: '1',
  );

  test(
    'a tafsir template without a file count fails before any fetch',
    () async {
      await serve((_) async => _ok('[]'));

      await expectLater(
        downloader.install(tafsirPack(fileCount: null)),
        throwsA(_packFailure('missing urlTemplate/fileCount')),
      );

      expect(adapter.requested, isEmpty);
      expect(await downloader.installedPacks(), isEmpty);
    },
  );

  test('a per-surah hash count mismatch fails before any fetch', () async {
    await serve((_) async => _ok('[]'));
    final pack = tafsirPack(fileCount: 2, sha256PerSurah: <String>['a' * 64]);

    await expectLater(
      downloader.install(pack),
      throwsA(_packFailure('hash count mismatch')),
    );

    expect(adapter.requested, isEmpty);
    expect(await downloader.installedPacks(), isEmpty);
  });

  test('an empty surah body names the failing surah', () async {
    await serve((_) async => _ok('[]'));

    await expectLater(
      downloader.install(tafsirPack()),
      throwsA(_packFailure('surah 1 is empty or not an array')),
    );

    expect(await downloader.installedPacks(), isEmpty);
    final libraryDir = Directory('${tempRoot.path}/library');
    expect(libraryDir.listSync(), isEmpty);
  });

  test('a single-file pack without a source URL fails fast', () async {
    await serve((_) async => _ok('{"quran":[]}'));
    const pack = LibraryPackInfo(
      id: 'tp0',
      kind: LibraryPackKind.translation,
      language: 'ar',
      titleAr: 'ترجمة',
      titleEn: 'Translation',
      approxSizeMb: 0.001,
      version: '1',
    );

    await expectLater(
      downloader.install(pack),
      throwsA(_packFailure('missing sourceUrl')),
    );

    expect(adapter.requested, isEmpty);
    expect(await downloader.installedPacks(), isEmpty);
  });

  test('a decoder failure maps to the parse PackFailure, no row', () async {
    await serve(
      (_) async => _ok('{"quran":[{"chapter":1,"verse":1,"text":"x"}]}'),
      (_) async => throw const FormatException('boom'),
    );

    await expectLater(
      downloader.install(translationPack()),
      throwsA(_packFailure('did not parse as JSON')),
    );

    expect(await downloader.installedPacks(), isEmpty);
  });

  test('reinstalling a pack updates its registry row in place', () async {
    await serve(
      (_) async => _ok('{"quran":[{"chapter":1,"verse":1,"text":"x"}]}'),
    );

    await downloader.install(translationPack(version: '1'));
    await downloader.install(translationPack(version: '2'));

    final rows = await downloader.installedPacks();
    expect(rows, hasLength(1));
    expect(rows.single.packId, 'tp9');
    expect(rows.single.version, '2');
  });

  test('hadith reads page, search and pick by number from the index', () async {
    await serve((_) async => _ok(hadithBody));
    await downloader.install(hadithPack());

    final page = await downloader.hadithPage('hm9', 0, 2);
    expect(page.$1, [(1, 'one'), (2, 'two')]);
    expect(page.$2, isTrue);

    final found = await downloader.hadithSearch('hm9', 'two');
    expect(found.$1, [(2, 'two')]);
    expect(found.$2, isFalse);

    final picked = await downloader.hadithByNumbers('hm9', {3, 1});
    expect(picked, [(1, 'one'), (3, 'three')]);
  });

  test(
    'hadith paging falls back to the pack file when the index breaks',
    () async {
      await serve((_) async => _ok(hadithBody));
      await downloader.install(hadithPack());
      await db.customStatement('DROP TABLE hadith_entries');

      final page = await downloader.hadithPage('hm9', 0, 10);

      expect(page.$1, [(1, 'one'), (2, 'two'), (3, 'three')]);
      expect(page.$2, isFalse);
    },
  );

  test(
    'a hadith index failure never fails an otherwise valid install',
    () async {
      await serve((_) async => _ok(hadithBody));
      await db.customStatement('DROP TABLE hadith_entries');

      final file = await downloader.install(hadithPack());

      expect(file.existsSync(), isTrue);
      expect(await downloader.isInstalledAny('hm9'), isTrue);
    },
  );

  test('uninstall swallows a broken hadith index cleanup', () async {
    await serve((_) async => _ok(hadithBody));
    final file = await downloader.install(hadithPack());
    await db.customStatement('DROP TABLE hadith_entries');

    await downloader.uninstall('hm9');

    expect(await downloader.isInstalledAny('hm9'), isFalse);
    expect(file.existsSync(), isFalse);
  });
}

// F18 (2026-12-07 audit): the composition root called PackDownloader's trim
// directly; the app layer now asks a core/domain port.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/domain/read_cache_trimmer.dart';
import 'package:quran_yahdi/features/library/data/pack_downloader.dart';

import 'support/test_db.dart';

void main() {
  test(
    'the downloader is the read-cache trimmer and trimming is safe',
    () async {
      final root = await Directory.systemTemp.createTemp('qy_trim');
      addTearDown(() => root.delete(recursive: true));
      final downloader = PackDownloader(
        newTestDb(),
        libraryRootResolver: () async => root,
      );

      expect(downloader, isA<ReadCacheTrimmer>());
      (downloader as ReadCacheTrimmer).trimReadCache();
    },
  );
}

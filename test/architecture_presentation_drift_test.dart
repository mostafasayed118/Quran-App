import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// No `presentation/` file may read the drift layer directly.
///
/// The set is empty on purpose. It used to hold two frozen-test
/// compatibility shims (`mushaf_page_block_rows`, `playback_row_entry`);
/// both now live in their feature's `data/` layer and are re-exported from the
/// same public path the frozen tests import, so the presentation layer is
/// drift-free while the tests keep compiling.
const Set<String> allowedPresentationDriftReaders = <String>{};

/// `data/` files that legitimately import `presentation/`, with the reason.
///
/// Both are row-typed compatibility entry points the frozen suite imports;
/// they re-export from the same public path, so no presentation code depends
/// on them. A third file is an architecture decision, not a convenience.
const Map<String, String> allowedDataPresentationImports = <String, String>{
  'lib/features/recitation/data/playback_row_entry.dart':
      'row-typed playSurah entry kept for the frozen recitation doubles',
  'lib/features/quran/data/mushaf_page_block_rows.dart':
      'row-typed page grouping kept for the frozen grouping test',
};

final _importRe = RegExp(r"(?:import|export)\s+'([^']+)'");

String? _resolve(String fileRel, String import) {
  if (import.startsWith('package:quran_yahdi/')) {
    return 'lib/${import.substring('package:quran_yahdi/'.length)}';
  }
  if (import.startsWith('dart:') || import.startsWith('package:')) return null;
  if (!import.startsWith('.')) return null;
  return p.posix.normalize(p.posix.join(p.posix.dirname(fileRel), import));
}

String? _layerOf(String libRel) {
  final match = RegExp(r'^lib/features/[a-z_]+/([a-z_]+)/').firstMatch(libRel);
  return match?.group(1);
}

void main() {
  test('presentation reads the drift layer only through the pinned shims', () {
    final readers = <String>{};
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.endsWith('.g.dart') ||
          entity.path.endsWith('.freezed.dart')) {
        continue;
      }
      final rel = p.posix.joinAll(p.split(entity.path));
      if (_layerOf(rel) != 'presentation') continue;
      for (final match in _importRe.allMatches(entity.readAsStringSync())) {
        final target = _resolve(rel, match.group(1)!);
        if (target == null) continue;
        if (target.startsWith('lib/core/db/')) readers.add(rel);
      }
    }

    expect(
      readers,
      allowedPresentationDriftReaders,
      reason:
          'a presentation file must not read drift rows directly — go '
          'through the feature\'s data/ layer. The pinned set is empty on '
          'purpose; adding a file needs its own ruling and reason here.',
    );
  });

  test('data imports presentation only through the pinned seams', () {
    final hits = <String, Set<String>>{};
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.endsWith('.g.dart') ||
          entity.path.endsWith('.freezed.dart')) {
        continue;
      }
      final rel = p.posix.joinAll(p.split(entity.path));
      if (_layerOf(rel) != 'data') continue;
      for (final match in _importRe.allMatches(entity.readAsStringSync())) {
        final target = _resolve(rel, match.group(1)!);
        if (target == null || !target.contains('/presentation/')) continue;
        (hits[rel] ??= <String>{}).add(target);
      }
    }

    expect(
      {
        for (final entry in hits.entries)
          entry.key: entry.value.toList()..sort(),
      },
      {
        'lib/features/recitation/data/playback_row_entry.dart': [
          'lib/features/recitation/presentation/playback/playback_cubit.dart',
        ],
        'lib/features/quran/data/mushaf_page_block_rows.dart': [
          'lib/features/quran/presentation/reader/mushaf_page_block.dart',
        ],
      },
      reason:
          'a data file importing presentation inverts the layers; the two '
          'pinned seams exist only for frozen doubles. '
          '${allowedDataPresentationImports.length} are documented above.',
    );
  });

  test('the scan actually reads the tree', () {
    final count = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .length;
    expect(count, greaterThan(100));
  });
}

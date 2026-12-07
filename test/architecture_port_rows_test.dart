// F17 (2026-12-07 audit): the legacy row-typed members of AyahLookup are kept
// only for frozen doubles; nothing enforced that new feature code avoids them.
// The domain-typed accessors (AyahLookupRefs) must be the only entry point
// outside the quran feature that owns the port.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _legacyMember = RegExp(r'\.(ayahById|surahById|ayahsForRange)\s*\(');

Iterable<File> _dartFiles(String root) =>
    Directory(root)
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));

List<String> offenders(String root) {
  final hits = <String>[];
  for (final file in _dartFiles('$root/lib')) {
    final rel = file.path.replaceAll('\\', '/');
    // The quran feature owns the port and its rows; core/domain declares them.
    if (rel.contains('/features/quran/')) continue;
    if (rel.contains('/core/domain/')) continue;
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      if (_legacyMember.hasMatch(lines[i])) {
        hits.add('$rel:${i + 1}: ${lines[i].trim()}');
      }
    }
  }
  return hits;
}

void main() {
  test('feature code outside quran uses the domain-typed port accessors', () {
    expect(
      offenders(Directory.current.path),
      isEmpty,
      reason:
          'use AyahLookupRefs (ayahRefById/surahRefById/ayahRefsForRange) '
          'or a core/domain port instead of the legacy row-typed members',
    );
  });

  test('the detector catches the legacy members and allows the refs', () {
    expect(_legacyMember.hasMatch('await port.ayahById(1);'), isTrue);
    expect(_legacyMember.hasMatch('await port.surahById(1);'), isTrue);
    expect(
      _legacyMember.hasMatch('await port.ayahsForRange(1, 1, 2);'),
      isTrue,
    );
    expect(_legacyMember.hasMatch('await port.ayahRefById(1);'), isFalse);
  });
}

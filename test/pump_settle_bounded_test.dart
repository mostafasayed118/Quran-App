// F41 (2026-12-07 audit): a bare pumpAndSettle has no timeout, so a
// drift-backed widget test can hang forever. 317 of 322 calls already passed
// a timeout; this pins that no new unbounded call lands.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _unbounded = RegExp(r'pumpAndSettle\(\s*\)');

List<String> unboundedCalls(String root) {
  final hits = <String>[];
  for (final entity in Directory('$root/test').listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final rel = entity.path.replaceAll('\\', '/');
    final lines = entity.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      if (_unbounded.hasMatch(lines[i])) hits.add('$rel:${i + 1}');
    }
  }
  return hits;
}

void main() {
  test('every pumpAndSettle in test/ is bounded by a timeout', () {
    expect(
      unboundedCalls(Directory.current.path),
      isEmpty,
      reason:
          'pass a timeout (pumpAndSettle(interval, phase, timeout)) or use '
          'bounded pump() calls: a drift-backed widget test can otherwise '
          'hang forever',
    );
  });

  test('the detector catches a bare call and allows a bounded one', () {
    // Adjacent literals so this file's own source never matches the scan.
    const bareCall =
        'await tester.pumpAndSettle('
        ');';
    expect(_unbounded.hasMatch(bareCall), isTrue);
    expect(
      _unbounded.hasMatch('await tester.pumpAndSettle(const Duration('),
      isFalse,
    );
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Bounded pump-loop waits shared by every integration journey.
///
/// House rule: no bare `pumpAndSettle` - drift streams keep the scheduler
/// busy, so each wait polls on a short pump step until its real condition
/// holds or the bound expires. A timeout fails with diagnostics (elapsed
/// wall time, poll count and a visible-text snapshot) so a CI failure shows
/// which screen the app was actually on instead of a bare finder miss. The
/// bound and the assertions after these waits are unchanged by design.
Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 15),
  Duration step = const Duration(milliseconds: 200),
  String? label,
}) async {
  final stopwatch = Stopwatch()..start();
  var polls = 0;
  while (finder.evaluate().isEmpty) {
    if (stopwatch.elapsed > timeout) {
      fail(
        _timeoutMessage(
          tester,
          label ?? 'waiting for $finder',
          stopwatch,
          polls,
          timeout,
          step,
        ),
      );
    }
    await tester.pump(step);
    polls++;
  }
}

/// The mirror of [waitFor]: polls until [finder] matches nothing.
Future<void> waitForGone(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 15),
  Duration step = const Duration(milliseconds: 200),
  String? label,
}) async {
  final stopwatch = Stopwatch()..start();
  var polls = 0;
  while (finder.evaluate().isNotEmpty) {
    if (stopwatch.elapsed > timeout) {
      fail(
        _timeoutMessage(
          tester,
          label ?? 'waiting for $finder to disappear',
          stopwatch,
          polls,
          timeout,
          step,
        ),
      );
    }
    await tester.pump(step);
    polls++;
  }
}

/// Polls until any of [finders] matches and returns the index of the first
/// matching finder, so callers can log which settle form appeared.
Future<int> waitForAny(
  WidgetTester tester,
  List<Finder> finders, {
  Duration timeout = const Duration(seconds: 15),
  Duration step = const Duration(milliseconds: 200),
  String? label,
}) async {
  final stopwatch = Stopwatch()..start();
  var polls = 0;
  while (true) {
    final matched = finders.indexWhere(
      (finder) => finder.evaluate().isNotEmpty,
    );
    if (matched >= 0) return matched;
    if (stopwatch.elapsed > timeout) {
      fail(
        _timeoutMessage(
          tester,
          label ?? 'waiting for any of $finders',
          stopwatch,
          polls,
          timeout,
          step,
        ),
      );
    }
    await tester.pump(step);
    polls++;
  }
}

String _timeoutMessage(
  WidgetTester tester,
  String what,
  Stopwatch stopwatch,
  int polls,
  Duration timeout,
  Duration step,
) {
  return 'timed out $what after ${stopwatch.elapsedMilliseconds}ms '
      '(timeout $timeout, polls $polls, step $step). '
      'Diagnostics: ${_diagnostics(tester)}';
}

/// A compact snapshot of what is on screen at timeout: the visible [Text]
/// strings plus counts for the structural widgets journey waits key on.
/// This distinguishes stuck-on-picker, still-loading and ready-but-wrong
/// states in CI logs without a full widget-tree dump.
String _diagnostics(WidgetTester tester) {
  final texts = <String>[];
  for (final widget in tester.widgetList(find.byType(Text))) {
    final text = widget as Text;
    final data = text.data ?? text.textSpan?.toPlainText() ?? '';
    if (data.isNotEmpty) texts.add(data);
    if (texts.length >= 40) break;
  }
  int count(Finder finder) => tester.widgetList(finder).length;
  return 'visibleTexts=[${texts.join(' | ')}] '
      'textFields=${count(find.byType(TextField))} '
      'listTiles=${count(find.byType(ListTile))} '
      'progressIndicators=${count(find.byType(CircularProgressIndicator))} '
      'refreshIndicators=${count(find.byType(RefreshIndicator))}';
}

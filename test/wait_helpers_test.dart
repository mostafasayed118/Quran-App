import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../integration_test/wait_helpers.dart';
import 'support/host.dart';

/// A delayed-appear / delayed-disappear fixture driven by fake-async timers,
/// so the condition waits resolve through real pump steps in microseconds of
/// wall time.
class _DelayedSwap extends StatefulWidget {
  const _DelayedSwap({
    required this.first,
    required this.second,
    required this.after,
  });

  final String first;
  final String second;
  final Duration after;

  @override
  State<_DelayedSwap> createState() => _DelayedSwapState();
}

class _DelayedSwapState extends State<_DelayedSwap> {
  bool _second = false;

  @override
  void initState() {
    super.initState();
    unawaited(
      Future<void>.delayed(widget.after, () {
        if (mounted) setState(() => _second = true);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text(_second ? widget.second : widget.first)),
    );
  }
}

void main() {
  testWidgets('waitFor succeeds when the widget appears after pumped frames', (
    tester,
  ) async {
    await pumpAppHost(
      tester,
      settle: false,
      home: const _DelayedSwap(
        first: 'loading',
        second: 'ready-text',
        after: Duration(milliseconds: 600),
      ),
    );
    await tester.pump();

    await waitFor(
      tester,
      find.text('ready-text'),
      timeout: const Duration(seconds: 5),
    );

    expect(find.text('ready-text'), findsOneWidget);
  });

  testWidgets(
    'waitForGone succeeds when the widget disappears after pumped frames',
    (tester) async {
      await pumpAppHost(
        tester,
        settle: false,
        home: const _DelayedSwap(
          first: 'picker-field',
          second: 'times-screen',
          after: Duration(milliseconds: 600),
        ),
      );
      await tester.pump();

      await waitForGone(
        tester,
        find.text('picker-field'),
        timeout: const Duration(seconds: 5),
      );

      expect(find.text('picker-field'), findsNothing);
      expect(find.text('times-screen'), findsOneWidget);
    },
  );

  testWidgets('waitForAny returns the index of the matching finder', (
    tester,
  ) async {
    await pumpAppHost(
      tester,
      settle: false,
      home: const _DelayedSwap(
        first: 'loading',
        second: 'second-option',
        after: Duration(milliseconds: 600),
      ),
    );
    await tester.pump();

    final matched = await waitForAny(tester, [
      find.text('never-shows'),
      find.text('second-option'),
    ], timeout: const Duration(seconds: 5));

    expect(matched, 1);
  });

  testWidgets('waitFor timeout failure carries visible-text diagnostics', (
    tester,
  ) async {
    await pumpAppHost(
      tester,
      settle: false,
      home: const Scaffold(body: Center(child: Text('still-on-screen'))),
    );
    await tester.pump();

    Object? caught;
    try {
      await waitFor(
        tester,
        find.text('never-appears'),
        timeout: const Duration(milliseconds: 300),
        label: 'diagnostic probe',
      );
    } on Object catch (error) {
      caught = error;
    }

    expect(
      caught,
      isA<TestFailure>().having(
        (TestFailure failure) => failure.message,
        'message',
        allOf(contains('diagnostic probe'), contains('still-on-screen')),
      ),
    );
  });
}

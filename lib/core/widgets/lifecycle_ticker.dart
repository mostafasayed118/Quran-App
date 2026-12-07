import 'dart:async';

import 'package:flutter/widgets.dart';

/// Runs [onTick] on a periodic timer, but only while the app is foregrounded.
///
/// A tick that is on screen is worth one per interval; a tick behind another
/// app is worth nothing, and the wakeup it costs is real. The timer is
/// cancelled on `inactive`/`paused`/`hidden` and restarted on `resumed`.
///
/// Mix into a [State]. [onTick] runs after [tickInterval] in the foreground and
/// never after dispose. This is the single lifecycle implementation; screens
/// that only need a side effect (a countdown refresh) and screens that rebuild
/// ([LifecycleTicker]) both use it.
mixin ForegroundTicker<T extends StatefulWidget> on State<T> {
  Timer? _ticker;
  late final WidgetsBindingObserver _observer = _ForegroundObserver(
    _handleLifecycle,
  );

  /// How often [onTick] runs while foregrounded.
  Duration get tickInterval => const Duration(seconds: 1);

  /// Called once per [tickInterval] in the foreground.
  void onTick();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(_observer);
    // A screen can mount while the app is already backgrounded (a
    // notification deep link, for example), so the binding's current state
    // decides, not the fact that initState ran.
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) _start();
  }

  void _start() {
    if (_ticker != null) return;
    _ticker = Timer.periodic(tickInterval, (_) {
      if (!mounted) return;
      onTick();
    });
  }

  void _stop() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _handleLifecycle(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _start();
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _stop();
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  void dispose() {
    _stop();
    WidgetsBinding.instance.removeObserver(_observer);
    super.dispose();
  }
}

/// Minimal [WidgetsBindingObserver]: only the lifecycle callback matters here,
/// and extending the class keeps every other member's default.
class _ForegroundObserver extends WidgetsBindingObserver {
  _ForegroundObserver(this._onState);

  final void Function(AppLifecycleState) _onState;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _onState(state);
}

/// Rebuilds a live value on a periodic [interval], but only while the app is
/// in the foreground.
///
/// [builder] receives the number of ticks that actually ran, starting at 0 and
/// continuing from where it stopped after a trip to the background. That count
/// is the observable a test can pin without depending on wall-clock time.
class LifecycleTicker extends StatefulWidget {
  const LifecycleTicker({
    super.key,
    required this.builder,
    this.interval = const Duration(seconds: 1),
  });

  /// Builds the tick-dependent subtree; [tick] increments once per [interval]
  /// spent in the foreground.
  final Widget Function(BuildContext context, int tick) builder;

  final Duration interval;

  @override
  State<LifecycleTicker> createState() => _LifecycleTickerState();
}

class _LifecycleTickerState extends State<LifecycleTicker>
    with ForegroundTicker<LifecycleTicker> {
  int _tick = 0;

  @override
  Duration get tickInterval => widget.interval;

  @override
  void onTick() => setState(() => _tick++);

  @override
  Widget build(BuildContext context) => widget.builder(context, _tick);
}

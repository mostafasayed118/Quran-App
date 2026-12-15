import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/features/qibla/presentation/qibla_cubit.dart';
import 'package:quran_yahdi/features/qibla/presentation/qibla_screen.dart';

import 'support/fakes.dart';
import 'support/host.dart';

class _FlakyCity implements CitySource {
  @override
  Future<List<City>> search(String query) async => const [];

  @override
  Future<List<City>> presets() async => const [];

  bool fail = true;
  City? selected = cairoCity;

  @override
  Future<City?> selectedCity() async {
    if (fail) throw StateError('city store unavailable');
    return selected;
  }

  @override
  Future<void> select(City city) async => selected = city;
}

void main() {
  Future<void> pumpScreen(WidgetTester tester, _FlakyCity city) async {
    final cubit = QiblaCubit(city: city, qibla: FakeQiblaService());
    addTearDown(cubit.close);
    await cubit.start();
    await pumpAppHost(
      tester,
      settle: false,
      wrap: (app) => BlocProvider<QiblaCubit>.value(value: cubit, child: app),
      home: const QiblaScreen(),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('a failed load retries in place into the dial', (tester) async {
    final city = _FlakyCity();
    await pumpScreen(tester, city);
    expect(find.text('أعِد المحاولة'), findsOneWidget);

    // Still failing: the pane stays, now over a repeated failure emission.
    await tester.tap(find.text('أعِد المحاولة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('أعِد المحاولة'), findsOneWidget);

    city.fail = false;
    await tester.tap(find.text('أعِد المحاولة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('١٣٧'), findsOneWidget);
  });

  testWidgets('a detached lifecycle event leaves the dial untouched', (
    tester,
  ) async {
    final city = _FlakyCity()..fail = false;
    await pumpScreen(tester, city);
    expect(find.textContaining('١٣٧'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.detached);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.textContaining('١٣٧'), findsOneWidget);
  });
}

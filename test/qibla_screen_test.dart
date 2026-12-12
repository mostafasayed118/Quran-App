import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/prayer/data/city_repository.dart';
import 'package:quran_yahdi/features/qibla/data/heading_service.dart';
import 'package:quran_yahdi/features/qibla/presentation/qibla_cubit.dart';
import 'package:quran_yahdi/features/qibla/presentation/qibla_screen.dart';

import 'support/fakes.dart';
import 'support/host.dart';
import 'support/test_db.dart';

void main() {
  late AppDatabase db;
  late CityRepository repo;

  setUp(() async {
    db = newTestDb();
    repo = CityRepository(db: db, loader: () async => [cairoCity.toJson()]);
  });

  Future<void> pumpHost(
    WidgetTester tester, {
    required bool seeded,
    HeadingService? heading,
  }) async {
    if (seeded) await repo.select(cairoCity);
    final cubit = QiblaCubit(
      city: repo,
      qibla: FakeQiblaService(),
      heading: heading,
    );
    addTearDown(cubit.close);
    await cubit.start();
    await pumpAppHost(
      tester,
      wrap: (app) => BlocProvider<QiblaCubit>.value(value: cubit, child: app),
      home: const QiblaScreen(),
    );
  }

  test(
    'cubit with no selection emits ready with null city and bearing',
    () async {
      final cubit = QiblaCubit(city: repo, qibla: FakeQiblaService());
      await cubit.reload();
      expect(cubit.state.city, isNull);
      expect(cubit.state.bearing, isNull);
      await cubit.close();
    },
  );

  testWidgets('seeded city renders the bearing dial with the rotated arrow', (
    tester,
  ) async {
    await pumpHost(tester, seeded: true);

    final rotated = find.byWidgetPredicate(
      (w) =>
          w is Transform &&
          w.child is Icon &&
          (w.child as Icon).icon == Icons.navigation &&
          !w.transform.isIdentity(),
    );
    expect(rotated, findsOneWidget);
    expect(find.textContaining('عن الشمال'), findsOneWidget);
    expect(find.textContaining('١٣٧'), findsOneWidget);
  });

  testWidgets('no city shows the prompt and the picker button', (tester) async {
    await pumpHost(tester, seeded: false);

    expect(find.text('لم تُحدَّد مدينة بعد'), findsOneWidget);
    expect(find.text('اختر مدينتك'), findsOneWidget);
  });

  testWidgets('live heading rotates the dial by bearing minus heading', (
    tester,
  ) async {
    final controller = StreamController<double>();
    addTearDown(controller.close);
    await pumpHost(
      tester,
      seeded: true,
      heading: HeadingService(streamFactory: () => controller.stream),
    );
    controller.add(90.0);
    await tester.pump();
    await tester.pump();

    final rotation = tester.widget<AnimatedRotation>(
      find.byType(AnimatedRotation),
    );
    expect(rotation.turns, closeTo((137.2 - 90) / 360.0, 1e-9));
    expect(find.text('المقياس حي'), findsOneWidget);
  });

  testWidgets('the arrow crosses north with a small step, not a full spin', (
    tester,
  ) async {
    final controller = StreamController<double>();
    addTearDown(controller.close);
    await pumpHost(
      tester,
      seeded: true,
      heading: HeadingService(streamFactory: () => controller.stream),
    );

    controller.add(120.0);
    await tester.pump();
    await tester.pump();
    final before = tester
        .widget<AnimatedRotation>(find.byType(AnimatedRotation))
        .turns;

    controller.add(140.0);
    await tester.pump();
    await tester.pump();
    final after = tester
        .widget<AnimatedRotation>(find.byType(AnimatedRotation))
        .turns;

    expect(
      after,
      lessThan(before),
      reason: 'the dial angle wraps past north; the turns must not',
    );
    expect(after, closeTo(before - 20 / 360.0, 1e-9));
  });

  testWidgets(
    'without a live heading the dial stays static and no hint shows',
    (tester) async {
      await pumpHost(tester, seeded: true);

      final rotation = tester.widget<AnimatedRotation>(
        find.byType(AnimatedRotation),
      );
      expect(rotation.turns, closeTo(137.2 / 360.0, 1e-9));
      expect(find.text('المقياس حي'), findsNothing);
    },
  );
}

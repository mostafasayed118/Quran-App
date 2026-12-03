import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/features/prayer/data/city_repository.dart';
import 'package:quran_yahdi/features/qibla/presentation/qibla_cubit.dart';
import 'package:quran_yahdi/features/qibla/presentation/qibla_screen.dart';

import 'support/fakes.dart';
import 'support/host.dart';
import 'support/test_db.dart';

void main() {
  test('Cairo is about 1,287 km from the Kaaba', () {
    expect(
      qiblaDistanceKm(const CityCoordinates(30.0444, 31.2357)),
      closeTo(1287, 20),
    );
  });

  test('the Kaaba is at zero distance from itself', () {
    expect(
      qiblaDistanceKm(const CityCoordinates(21.4225, 39.8262)),
      closeTo(0, 0.001),
    );
  });

  testWidgets('the qibla screen shows the distance under the bearing', (
    tester,
  ) async {
    final db = newTestDb();
    addTearDown(db.close);
    final repo = CityRepository(
      db: db,
      loader: () async => [cairoCity.toJson()],
    );
    await repo.select(cairoCity);
    final cubit = QiblaCubit(city: repo, qibla: FakeQiblaService());
    addTearDown(cubit.close);
    await cubit.start();

    await pumpAppHost(
      tester,
      wrap: (app) => BlocProvider<QiblaCubit>.value(value: cubit, child: app),
      home: const QiblaScreen(),
    );

    expect(find.textContaining('المسافة إلى الكعبة'), findsOneWidget);
  });
}

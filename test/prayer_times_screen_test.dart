import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/prayer/data/city_repository.dart';
import 'package:quran_yahdi/features/prayer/data/prayer_time_service.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_cubit.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_times/prayer_times_screen.dart';

import 'support/fakes.dart';
import 'support/host.dart';
import 'support/prayer_fixtures.dart' show FakePrayerTimeService;
import 'support/test_db.dart';

void main() {
  late AppDatabase db;
  late CityRepository repo;
  late FakePrayerTimeService fake;

  setUp(() async {
    db = newTestDb();
    repo = CityRepository(db: db, loader: () async => [cairoCity.toJson()]);
    fake = FakePrayerTimeService()
      ..todayResult = [
        PrayerChoice(PrayerName.fajr, DateTime(2026, 3, 15, 4, 45)),
        PrayerChoice(PrayerName.sunrise, DateTime(2026, 3, 15, 6, 10)),
        PrayerChoice(PrayerName.dhuhr, DateTime(2026, 3, 15, 12, 5)),
        PrayerChoice(PrayerName.asr, DateTime(2026, 3, 15, 15, 35)),
        PrayerChoice(PrayerName.maghrib, DateTime(2026, 3, 15, 18, 5)),
        PrayerChoice(PrayerName.isha, DateTime(2026, 3, 15, 19, 30)),
      ]
      ..nextResult = PrayerChoice(
        PrayerName.asr,
        DateTime(2026, 3, 15, 15, 35),
      );
  });

  Future<void> pumpHost(WidgetTester tester) async {
    final cubit = PrayerTimesCubit(prayer: fake, city: repo);
    addTearDown(cubit.close);
    await cubit.start();
    await pumpAppHost(
      tester,
      wrap: (app) =>
          BlocProvider<PrayerTimesCubit>.value(value: cubit, child: app),
      home: const PrayerTimesScreen(),
    );
  }

  testWidgets('no city selected shows the prompt and picker button', (
    tester,
  ) async {
    await pumpHost(tester);

    expect(find.text('لم تُحدَّد مدينة بعد'), findsOneWidget);
    expect(find.text('اختر مدينتك'), findsOneWidget);
  });

  testWidgets('selected city renders six labeled times with next highlighted', (
    tester,
  ) async {
    await repo.select(cairoCity);
    await pumpHost(tester);

    expect(find.text('القاهرة'), findsOneWidget);
    expect(find.text('فجر'), findsOneWidget);
    expect(find.text('شروق'), findsOneWidget);
    expect(find.text('الظهر'), findsOneWidget);
    expect(find.text('العصر'), findsOneWidget);
    expect(find.text('المغرب'), findsOneWidget);
    expect(find.text('العشاء'), findsOneWidget);
    expect(find.text('٠٤:٤٥'), findsOneWidget);
    expect(find.byIcon(Icons.schedule), findsOneWidget);
  });
}

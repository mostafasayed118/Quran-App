import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/prayer_times.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_month/prayer_month_cubit.dart';
import 'package:quran_yahdi/features/prayer/presentation/prayer_month/prayer_month_screen.dart';

import 'support/host.dart';

class _City implements CitySource {
  @override
  Future<List<City>> search(String query) async => const [];

  @override
  Future<List<City>> presets() async => const [];

  const _City();

  @override
  Future<City?> selectedCity() async => const City(
    id: 'cairo',
    nameAr: 'القاهرة',
    nameEn: 'Cairo',
    lat: 30.0444,
    lng: 31.2357,
  );

  @override
  Future<void> select(City city) async {}
}

class _Prayer implements PrayerTimesPort {
  @override
  List<PrayerChoice> today(CityCoordinates c, DateTime dayLocal) => [
    PrayerChoice(
      PrayerName.fajr,
      DateTime(dayLocal.year, dayLocal.month, dayLocal.day, 5),
    ),
    PrayerChoice(
      PrayerName.dhuhr,
      DateTime(dayLocal.year, dayLocal.month, dayLocal.day, 12),
    ),
    PrayerChoice(
      PrayerName.asr,
      DateTime(dayLocal.year, dayLocal.month, dayLocal.day, 15),
    ),
    PrayerChoice(
      PrayerName.maghrib,
      DateTime(dayLocal.year, dayLocal.month, dayLocal.day, 17, 30),
    ),
    PrayerChoice(
      PrayerName.isha,
      DateTime(dayLocal.year, dayLocal.month, dayLocal.day, 19),
    ),
  ];

  @override
  PrayerChoice nextPrayer(CityCoordinates c, DateTime whenLocal) =>
      PrayerChoice(PrayerName.fajr, whenLocal.add(const Duration(hours: 1)));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  late List<MethodCall> calls;

  setUp(() {
    calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return 'success';
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('tapping share sends the month timetable to the sheet', (
    tester,
  ) async {
    final cubit = PrayerMonthCubit(
      city: const _City(),
      prayer: _Prayer(),
      clock: () => DateTime(2026, 11, 15),
    );
    addTearDown(cubit.close);
    await cubit.start();

    await pumpAppHost(
      tester,
      home: BlocProvider<PrayerMonthCubit>.value(
        value: cubit,
        child: const PrayerMonthScreen(),
      ),
    );

    await tester.tap(find.byIcon(Icons.share_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(calls, hasLength(1));
    expect(calls.single.method, 'share');
    final args = calls.single.arguments as Map<dynamic, dynamic>;
    final text = args['text'] as String;
    expect(text, contains('القاهرة'));
    expect(text, contains('نوفمبر'));
    expect(text, contains('فجر'));
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/core/domain/onboarding_status.dart';
import 'package:quran_yahdi/core/domain/prayer_config.dart';
import 'package:quran_yahdi/core/domain/reminders.dart';
import 'package:quran_yahdi/core/theme/app_theme.dart';
import 'package:quran_yahdi/core/utils/app_routes.dart';
import 'package:quran_yahdi/features/onboarding/presentation/onboarding_cubit.dart';
import 'package:quran_yahdi/features/onboarding/presentation/onboarding_screen.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

class _City implements CitySource {
  _City(this.city);

  City? city;

  @override
  Future<City?> selectedCity() async => city;

  @override
  Future<void> select(City value) async {
    city = value;
  }
}

class _Status implements OnboardingStatusSource {
  _Status();

  bool completed = false;
  int writes = 0;

  @override
  Future<bool> isCompleted() async => completed;

  @override
  Future<void> markCompleted() async {
    writes++;
    completed = true;
  }
}

class _Scheduler implements ReminderSchedulerPort {
  int requests = 0;

  @override
  Future<bool> ensurePermissions() async {
    requests++;
    return true;
  }

  @override
  Future<bool> ensureExactAlarms() async => true;

  @override
  Future<void> scheduleAll(List<ScheduledReminder> reminders) async {}
}

class _Config implements PrayerConfigSource {
  _Config();

  PrayerConfig config = PrayerConfig.egyptian;
  int saves = 0;

  @override
  PrayerConfig get current => config;

  @override
  Stream<PrayerConfig> get changes => const Stream<PrayerConfig>.empty();

  @override
  Future<PrayerConfig> load() async => config;

  @override
  Future<void> save(PrayerConfig value) async {
    saves++;
    config = value;
  }
}

const _cairo = City(
  id: 'cairo',
  nameAr: 'القاهرة',
  nameEn: 'Cairo',
  lat: 30.0444,
  lng: 31.2357,
);

const _saoPaulo = City(
  id: 'br-sao-paulo',
  nameAr: 'ساو باولو',
  nameEn: 'Sao Paulo',
  lat: -23.5505,
  lng: -46.6333,
);

/// A tiny router so the screen can push the city picker and pop on finish.
Widget _host({
  required Widget home,
  double? textScale,
  Locale locale = const Locale('ar'),
}) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      GoRoute(
        path: AppRoutes.onboardingCity,
        builder: (_, _) => const Scaffold(body: Text('city-picker')),
      ),
    ],
  );
  return MaterialApp.router(
    routerConfig: router,
    locale: locale,
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.light,
    builder: textScale == null
        ? null
        : (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  OnboardingCubit cubit, {
  double? textScale,
  Locale locale = const Locale('ar'),
}) async {
  await tester.pumpWidget(
    _host(
      locale: locale,
      textScale: textScale,
      home: BlocProvider<OnboardingCubit>.value(
        value: cubit,
        child: const OnboardingScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 10),
  );
}

/// Brings [finder] fully on screen. The list builds a cache extent past the
/// viewport, so a target can already be in the tree while still untappable.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 10),
  );
}

/// The welcome page is longer than the test viewport, so the CTA is reached
/// the same way a user reaches it: by scrolling.
Future<void> _openSetup(WidgetTester tester) async {
  final cta = find.text('متابعة').evaluate().isNotEmpty
      ? find.text('متابعة')
      : find.text('Continue');
  await _scrollTo(tester, cta);
  await tester.tap(cta);
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 10),
  );
}

void main() {
  testWidgets('the welcome step leads to the setup step', (tester) async {
    final cubit = OnboardingCubit(
      city: _City(null),
      status: _Status(),
      reminders: _Scheduler(),
      prayerConfig: _Config(),
    );
    addTearDown(cubit.close);
    await cubit.start();

    await _pump(tester, cubit);

    expect(find.text('الخطوة ١ من ٢'), findsOneWidget);
    expect(find.text('أهلاً بك في قرآن يهدي'), findsOneWidget);
    expect(find.text('مصحف مريح بدقة عالية'), findsOneWidget);

    await _openSetup(tester);

    expect(find.text('الخطوة ٢ من ٢'), findsOneWidget);
    expect(find.text('اختر مدينتك'), findsOneWidget);
    expect(find.text('تفعيل تذكير الصلوات'), findsOneWidget);
    expect(find.text('طريقة حساب المواقيت'), findsOneWidget);

    await _scrollTo(tester, find.text('ابدأ الاستخدام'));
    expect(find.text('ابدأ الاستخدام'), findsOneWidget);
  });

  testWidgets('the city step opens the flow-scoped picker route', (
    tester,
  ) async {
    final cubit = OnboardingCubit(
      city: _City(null),
      status: _Status(),
      reminders: _Scheduler(),
      prayerConfig: _Config(),
    );
    addTearDown(cubit.close);
    await cubit.start();

    await _pump(tester, cubit);
    await _openSetup(tester);

    await tester.tap(find.text('اختر مدينتك'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    // A sub-route of the flow, not the standalone picker: while the flag is
    // unset the gate redirects every other route, which used to collapse the
    // picker to a single page and break its pop.
    expect(find.text('city-picker'), findsOneWidget);
  });

  testWidgets('start stores the flag', (tester) async {
    final status = _Status();
    final cubit = OnboardingCubit(
      city: _City(null),
      status: status,
      reminders: _Scheduler(),
      prayerConfig: _Config(),
    );
    addTearDown(cubit.close);
    await cubit.start();

    await _pump(tester, cubit);
    await _openSetup(tester);
    await _scrollTo(tester, find.text('ابدأ الاستخدام'));
    await tester.tap(find.text('ابدأ الاستخدام'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(status.writes, 1);
    expect(status.completed, isTrue);
  });

  testWidgets('skip stores the flag too', (tester) async {
    final status = _Status();
    final cubit = OnboardingCubit(
      city: _City(null),
      status: status,
      reminders: _Scheduler(),
      prayerConfig: _Config(),
    );
    addTearDown(cubit.close);
    await cubit.start();

    await _pump(tester, cubit);

    await tester.tap(find.text('تخطّي'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(status.writes, 1);
  });

  testWidgets('a selected city shows its name and a change action', (
    tester,
  ) async {
    final cubit = OnboardingCubit(
      city: _City(_cairo),
      status: _Status(),
      reminders: _Scheduler(),
      prayerConfig: _Config(),
    );
    addTearDown(cubit.close);
    await cubit.start();

    await _pump(tester, cubit);
    await _openSetup(tester);

    expect(find.text('المدينة: القاهرة'), findsOneWidget);
    expect(find.text('تغيير المدينة'), findsOneWidget);

    // The coordinates carry the localized hemisphere word: without an
    // explicit LTR direction RTL bidi reorders the two values on screen.
    final coordinates = tester
        .widgetList<Text>(find.byType(Text))
        .firstWhere((text) => (text.data ?? '').contains('° شمال'));
    expect(coordinates.textDirection, TextDirection.ltr);
  });

  testWidgets('southern and western coordinates keep their hemisphere', (
    tester,
  ) async {
    final cubit = OnboardingCubit(
      city: _City(_saoPaulo),
      status: _Status(),
      reminders: _Scheduler(),
      prayerConfig: _Config(),
    );
    addTearDown(cubit.close);
    await cubit.start();
    await _pump(tester, cubit);
    await _openSetup(tester);

    expect(find.text('٢٣.٥٥٠٥° جنوب، ٤٦.٦٣٣٣° غرب'), findsOneWidget);
  });

  testWidgets('english locale keeps the N/S/E/W hemisphere letters', (
    tester,
  ) async {
    final cubit = OnboardingCubit(
      city: _City(_saoPaulo),
      status: _Status(),
      reminders: _Scheduler(),
      prayerConfig: _Config(),
    );
    addTearDown(cubit.close);
    await cubit.start();
    await _pump(tester, cubit, locale: const Locale('en'));
    await _openSetup(tester);

    expect(find.text('23.5505° S, 46.6333° W'), findsOneWidget);
  });

  testWidgets('the reminder action asks through the scheduler seam', (
    tester,
  ) async {
    final scheduler = _Scheduler();
    final cubit = OnboardingCubit(
      city: _City(null),
      status: _Status(),
      reminders: scheduler,
      prayerConfig: _Config(),
    );
    addTearDown(cubit.close);
    await cubit.start();

    await _pump(tester, cubit);
    await _openSetup(tester);

    await tester.tap(find.text('تفعيل'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(scheduler.requests, 1);
    expect(find.text('التنبيهات مفعّلة'), findsOneWidget);
  });

  testWidgets('the method card opens the sheet and persists the selection', (
    tester,
  ) async {
    final config = _Config();
    final cubit = OnboardingCubit(
      city: _City(null),
      status: _Status(),
      reminders: _Scheduler(),
      prayerConfig: config,
    );
    addTearDown(cubit.close);
    await cubit.start();

    await _pump(tester, cubit);
    await _openSetup(tester);

    expect(find.text('الهيئة المصرية العامة للمساحة'), findsOneWidget);

    await tester.tap(find.text('تغيير'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
    await tester.tap(find.text('رابطة العالم الإسلامي'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(config.saves, 1);
    expect(config.config.method, PrayerCalculationMethod.muslimWorldLeague);
    expect(find.text('رابطة العالم الإسلامي'), findsOneWidget);
  });

  testWidgets('320 dp at textScale 2.0 keeps the step action intact', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final cubit = OnboardingCubit(
      city: _City(_cairo),
      status: _Status(),
      reminders: _Scheduler(),
      prayerConfig: _Config(),
    );
    addTearDown(cubit.close);
    await cubit.start();

    await _pump(tester, cubit, textScale: 2.0);
    expect(tester.takeException(), isNull);

    await _openSetup(tester);
    await _scrollTo(tester, find.text('تغيير المدينة'));
    expect(find.text('تغيير المدينة'), findsOneWidget);

    await _scrollTo(tester, find.text('ابدأ الاستخدام'));
    expect(tester.takeException(), isNull);
    expect(find.text('ابدأ الاستخدام'), findsOneWidget);
  });
}

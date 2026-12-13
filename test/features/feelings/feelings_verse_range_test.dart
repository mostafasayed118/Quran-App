import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/app/di/injector.dart';
import 'package:quran_yahdi/app/router.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/utils/app_routes.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';

import '../../support/host.dart';
import '../../support/test_db.dart';

void main() {
  late AppDatabase db;
  late GoRouter router;

  setUp(() async {
    db = newTestDb();
    await db.batch((batch) {
      batch.insertAll(db.ayahs, [
        AyahsCompanion.insert(
          id: const Value(100),
          surahId: 13,
          numberInSurah: 1,
          juz: 13,
          page: 255,
          textUthmani: 'الر',
          textImlaei: 'الر',
        ),
        AyahsCompanion.insert(
          id: const Value(101),
          surahId: 13,
          numberInSurah: 2,
          juz: 13,
          page: 255,
          textUthmani: 'كتاب',
          textImlaei: 'كتاب',
        ),
      ]);
    });
    getIt.registerSingleton<AyahRepository>(AyahRepository(db));

    final verseRoute = AppRouter.router.configuration.routes
        .whereType<GoRoute>()
        .where((route) => route.path == AppRoutes.feelingsVerse)
        .toList();
    expect(verseRoute, hasLength(1));
    router = GoRouter(
      initialLocation: AppRoutes.home,
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Scaffold(body: Text('HOME')),
        ),
        ...verseRoute,
      ],
    );
  });

  tearDown(() async {
    router.dispose();
    await getIt.unregister<AyahRepository>();
    await db.close();
  });

  testWidgets('out-of-range surah routes to feelingsInvalidParams', (
    tester,
  ) async {
    await tester.pumpWidget(
      routedAppShell(router: router, locale: const Locale('en')),
    );

    router.go('${AppRoutes.feelingsVerse}?feeling=qalaq&surah=115&ayah=1');
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('The required data is invalid.'), findsOneWidget);
    expect(find.text('Invalid verse'), findsNothing);
  });

  testWidgets('out-of-range ayah routes to feelingsInvalidParams', (
    tester,
  ) async {
    await tester.pumpWidget(
      routedAppShell(router: router, locale: const Locale('en')),
    );

    router.go('${AppRoutes.feelingsVerse}?feeling=qalaq&surah=13&ayah=99');
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );

    expect(find.text('The required data is invalid.'), findsOneWidget);
    expect(find.text('Invalid verse'), findsNothing);
  });
}

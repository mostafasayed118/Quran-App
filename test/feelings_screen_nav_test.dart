import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/utils/app_routes.dart';
import 'package:quran_yahdi/features/feelings/data/feelings_repository.dart';
import 'package:quran_yahdi/features/feelings/domain/feeling.dart';
import 'package:quran_yahdi/features/feelings/domain/saved_feeling_verse.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_cubit.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_screen.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/uthmani_text_source.dart';

import 'support/host.dart';
import 'support/test_db.dart';

class _EmptyUthmani implements UthmaniTextSource {
  @override
  Future<Map<int, String>> forSurah(int surahId) async => const {};

  @override
  Future<String?> forAyah(int surahId, int ayah) async => null;
}

class _Repo extends FeelingsRepository {
  _Repo(AppDatabase db) : super(db, _EmptyUthmani(), AyahRepository(db));

  final controller = StreamController<List<SavedFeelingVerse>>.broadcast();

  @override
  Stream<List<SavedFeelingVerse>> watchSaved() => controller.stream;
}

SavedFeelingVerse _row(int id) => SavedFeelingVerse(
  id: id,
  ayahId: id,
  feeling: FeelingKey.qalaq,
  createdAt: DateTime(2026, 12, 6),
);

void main() {
  Future<FeelingsCubit> pumpRouted(
    WidgetTester tester,
    _Repo repo,
  ) async {
    final cubit = FeelingsCubit(repo);
    addTearDown(cubit.close);
    addTearDown(repo.controller.close);
    final started = cubit.start();
    addTearDown(() async => started);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => BlocProvider<FeelingsCubit>.value(
            value: cubit,
            child: const FeelingsScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.feelingsSaved,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('stub-saved'))),
        ),
        GoRoute(
          path: AppRoutes.feelingsVerse,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('stub-verse'))),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(routedAppShell(router: router));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    return cubit;
  }

  Future<void> emitReady(WidgetTester tester, _Repo repo) async {
    repo.controller.add([_row(1), _row(2)]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('a failed load renders the error pane with its retry', (
    tester,
  ) async {
    final repo = _Repo(newTestDb());
    await pumpRouted(tester, repo);

    repo.controller.addError(StateError('watch broke'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('أعِد المحاولة'), findsOneWidget);
  });

  testWidgets('the saved-verses button opens the saved route', (
    tester,
  ) async {
    final repo = _Repo(newTestDb());
    await pumpRouted(tester, repo);
    await emitReady(tester, repo);

    await tester.dragUntilVisible(
      find.byIcon(Icons.bookmark_border),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.bookmark_border));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('stub-saved'), findsOneWidget);
  });

  testWidgets('the hero read action opens the verse route', (tester) async {
    final repo = _Repo(newTestDb());
    await pumpRouted(tester, repo);
    await emitReady(tester, repo);

    await tester.ensureVisible(find.text('اقرأ الآية'));
    await tester.tap(find.text('اقرأ الآية'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('stub-verse'), findsOneWidget);
  });
}

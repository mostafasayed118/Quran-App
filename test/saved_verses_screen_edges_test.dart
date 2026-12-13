import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/domain/ayah_lookup.dart';
import 'package:quran_yahdi/core/utils/app_routes.dart';
import 'package:quran_yahdi/features/feelings/data/feelings_repository.dart';
import 'package:quran_yahdi/features/feelings/domain/feeling.dart';
import 'package:quran_yahdi/features/feelings/domain/saved_feeling_verse.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_state.dart';
import 'package:quran_yahdi/features/feelings/presentation/saved_verses_cubit.dart';
import 'package:quran_yahdi/features/feelings/presentation/saved_verses_screen.dart';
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
  bool failDelete = false;
  int watchCalls = 0;
  final List<SavedFeelingVerse> rows = <SavedFeelingVerse>[];

  @override
  Stream<List<SavedFeelingVerse>> watchSaved() {
    watchCalls++;
    return controller.stream;
  }

  @override
  Future<void> delete(int id) async {
    if (failDelete) throw StateError('delete write failed');
    rows.removeWhere((row) => row.id == id);
  }
}

class _Lookup implements AyahLookup {
  @override
  Future<Ayah?> ayahById(int ayahId) async => Ayah(
    id: ayahId,
    surahId: 2,
    numberInSurah: 3,
    juz: 1,
    page: 1,
    textUthmani: 'نص',
    textImlaei: 'نص',
    sajda: false,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _verse = SavedFeelingVerse(
  id: 7,
  ayahId: 10,
  feeling: FeelingKey.amal,
  createdAt: DateTime(2026, 11, 22, 10, 30),
);

Future<SavedVersesCubit> _pumpScreen(WidgetTester tester, _Repo repo) async {
  final cubit = SavedVersesCubit(repo, lookup: _Lookup());
  addTearDown(cubit.close);
  addTearDown(repo.controller.close);
  await cubit.start();
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => BlocProvider<SavedVersesCubit>.value(
          value: cubit,
          child: const SavedVersesScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.reader,
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('stub-reader'))),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(routedAppShell(router: router));
  // The loading view spins forever, so bounded pumps replace a settle.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  return cubit;
}

Future<void> _emitReady(WidgetTester tester, _Repo repo) async {
  repo.rows.add(_verse);
  repo.controller.add(List<SavedFeelingVerse>.of(repo.rows));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('a failed watch renders the error pane with its retry', (
    tester,
  ) async {
    final repo = _Repo(newTestDb());
    await _pumpScreen(tester, repo);

    repo.controller.addError(StateError('watch broke'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.textContaining('حدث خطأ'), findsOneWidget);
    expect(find.text('أعِد المحاولة'), findsOneWidget);
  });

  test(
    'retry resubscribes after a failed watch and renders the verse',
    () async {
      final repo = _Repo(newTestDb());
      final cubit = SavedVersesCubit(repo, lookup: _Lookup());
      addTearDown(cubit.close);
      addTearDown(repo.controller.close);
      await cubit.start();

      repo.controller.addError(StateError('watch broke'));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, isA<SavedVersesFailed>());

      await cubit.retry();
      expect(repo.watchCalls, 2);

      repo.rows.add(_verse);
      repo.controller.add(List<SavedFeelingVerse>.of(repo.rows));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state, isA<SavedVersesReady>());
    },
  );

  testWidgets('tapping a resolved verse opens its reader route', (
    tester,
  ) async {
    final repo = _Repo(newTestDb());
    await _pumpScreen(tester, repo);
    await _emitReady(tester, repo);

    await tester.tap(find.byType(ListTile));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('stub-reader'), findsOneWidget);
  });

  testWidgets('a failed delete surfaces the generic error toast', (
    tester,
  ) async {
    final repo = _Repo(newTestDb())..failDelete = true;
    await _pumpScreen(tester, repo);
    await _emitReady(tester, repo);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.textContaining('حدث خطأ'), findsOneWidget);
  });
}

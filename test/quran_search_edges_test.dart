import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/features/quran/data/quran_search_source.dart';
import 'package:quran_yahdi/features/quran/presentation/search/quran_search_cubit.dart';
import 'package:quran_yahdi/features/quran/presentation/search/quran_search_screen.dart';

import 'support/host.dart';

QuranSearchHit _hit(int ayahId) => QuranSearchHit(
  ayahId: ayahId,
  surahId: 2,
  numberInSurah: ayahId,
  surahNameAr: 'البقرة',
  textImlaei: 'نص الآية رقم $ayahId',
);

class _ScriptedSource implements QuranSearchSource {
  bool failFirstSearch = false;
  bool failFirstPageTwo = false;
  bool emptyResults = false;
  int _searchCalls = 0;
  int _pageTwoCalls = 0;

  @override
  Future<QuranSearchPage> search(
    String query, {
    int? afterAyahId,
    int limit = kQuranSearchPageSize,
  }) async {
    if (afterAyahId == null) {
      _searchCalls++;
      if (failFirstSearch && _searchCalls == 1) {
        throw StateError('search store unavailable');
      }
      if (emptyResults) {
        return const QuranSearchPage(hits: [], total: 0, hasMore: false);
      }
      return QuranSearchPage(hits: [_hit(10)], total: 2, hasMore: true);
    }
    _pageTwoCalls++;
    if (failFirstPageTwo && _pageTwoCalls == 1) {
      throw StateError('page store unavailable');
    }
    return QuranSearchPage(hits: [_hit(11)], total: 2, hasMore: false);
  }
}

Future<void> _settle(WidgetTester tester) async {
  // The search field keeps its cursor animation alive, so a settle would
  // never finish; bounded pumps are the house pattern here.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  Future<QuranSearchCubit> pumpSearch(
    WidgetTester tester,
    _ScriptedSource source,
  ) async {
    final cubit = QuranSearchCubit(source);
    addTearDown(cubit.close);
    await pumpAppHost(
      tester,
      home: BlocProvider<QuranSearchCubit>.value(
        value: cubit,
        child: const QuranSearchScreen(),
      ),
    );
    return cubit;
  }

  testWidgets('a failed search retries from the error pane', (tester) async {
    final source = _ScriptedSource()..failFirstSearch = true;
    await pumpSearch(tester, source);

    await tester.enterText(find.byType(TextField), 'الصلاة');
    await _settle(tester);
    expect(find.text('أعِد المحاولة'), findsOneWidget);

    await tester.tap(find.text('أعِد المحاولة'));
    await _settle(tester);

    expect(find.text('نص الآية رقم 10'), findsOneWidget);
  });

  testWidgets('a usable query with no hits shows the no-results state', (
    tester,
  ) async {
    final source = _ScriptedSource()..emptyResults = true;
    await pumpSearch(tester, source);

    await tester.enterText(find.byType(TextField), 'شيء غير موجود');
    await _settle(tester);

    expect(find.text('لا نتائج مطابقة'), findsOneWidget);
  });

  testWidgets('a failed next page offers retry and then appends', (
    tester,
  ) async {
    final source = _ScriptedSource()..failFirstPageTwo = true;
    final cubit = await pumpSearch(tester, source);

    await tester.enterText(find.byType(TextField), 'الصلاة');
    await _settle(tester);
    expect(find.text('نص الآية رقم 10'), findsOneWidget);

    await cubit.loadMore();
    await _settle(tester);
    expect(find.text('أعِد المحاولة'), findsOneWidget);

    await tester.tap(find.text('أعِد المحاولة'));
    await _settle(tester);

    expect(find.text('نص الآية رقم 10'), findsOneWidget);
    expect(find.text('نص الآية رقم 11'), findsOneWidget);
  });
}

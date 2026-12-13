import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/bookmark_meta.dart';
import 'package:quran_yahdi/features/quran/presentation/bookmarks/bookmark_meta_cubit.dart';
import 'package:quran_yahdi/features/quran/presentation/bookmarks/bookmarks_cubit.dart';
import 'package:quran_yahdi/features/quran/presentation/bookmarks/bookmarks_screen.dart';

import 'support/host.dart';
import 'support/test_db.dart';

class _TeardownSafeAyahRepository extends AyahRepository {
  _TeardownSafeAyahRepository(super.db, {required this.entries});

  final List<BookmarkEntry> entries;

  @override
  Stream<List<BookmarkEntry>> watchBookmarkEntries() => Stream.value(entries);
}

class _MetaSource implements BookmarkMetaSource {
  _MetaSource(this.entries);

  Map<int, BookmarkMetaEntry> entries;
  bool failSave = false;

  @override
  Future<Map<int, BookmarkMetaEntry>> load() async => entries;

  @override
  Future<void> save(Map<int, BookmarkMetaEntry> next) async {
    if (failSave) throw StateError('disk full');
    entries = next;
  }
}

BookmarkEntry _entry(String text) => BookmarkEntry(
  ayah: Ayah(
    id: 9,
    surahId: 2,
    numberInSurah: 2,
    juz: 1,
    page: 2,
    textUthmani: text,
    textImlaei: text,
    sajda: false,
  ),
);

Future<void> _settle(WidgetTester tester) => tester.pumpAndSettle(
  const Duration(milliseconds: 100),
  EnginePhase.sendSemanticsUpdate,
  const Duration(seconds: 10),
);

void main() {
  late AppDatabase db;
  late _MetaSource source;
  late BookmarksCubit bookmarks;
  late BookmarkMetaCubit meta;

  setUp(() async {
    db = newTestDb();
    source = _MetaSource({
      9: const BookmarkMetaEntry(folder: 'تفسير', note: 'ملاحظة قديمة'),
    });
    bookmarks = BookmarksCubit(
      _TeardownSafeAyahRepository(db, entries: [_entry('ذلك الكتاب')]),
    );
    meta = BookmarkMetaCubit(source: source);
    addTearDown(bookmarks.close);
    addTearDown(meta.close);
    addTearDown(db.close);
    await bookmarks.start();
    await meta.start();
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<BookmarksCubit>.value(value: bookmarks),
          BlocProvider<BookmarkMetaCubit>.value(value: meta),
        ],
        child: appShell(home: const BookmarksScreen(showMeta: true)),
      ),
    );
    await _settle(tester);
  }

  Finder chip() => find.widgetWithText(ActionChip, 'تفسير');

  Future<void> openActions(WidgetTester tester) async {
    await tester.longPress(chip());
    await _settle(tester);
    expect(find.text('إعادة تسمية المجلد'), findsOneWidget);
    expect(find.text('حذف المجلد'), findsOneWidget);
  }

  testWidgets('long-press rename saves the new folder name everywhere', (
    tester,
  ) async {
    await pumpScreen(tester);
    await openActions(tester);

    await tester.tap(find.text('إعادة تسمية المجلد'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), 'تدبر');
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ'));
    await _settle(tester);

    expect(source.entries[9]?.folder, 'تدبر');
    expect(source.entries[9]?.note, 'ملاحظة قديمة');
    expect(find.widgetWithText(ActionChip, 'تدبر'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'تفسير'), findsNothing);
  });

  testWidgets('a blank folder name keeps the rename dialog open', (
    tester,
  ) async {
    await pumpScreen(tester);
    await openActions(tester);

    await tester.tap(find.text('إعادة تسمية المجلد'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ'));
    await _settle(tester);

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(source.entries[9]?.folder, 'تفسير');
  });

  testWidgets('cancelling the rename dialog leaves the folder untouched', (
    tester,
  ) async {
    await pumpScreen(tester);
    await openActions(tester);

    await tester.tap(find.text('إعادة تسمية المجلد'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), 'تدبر');
    await tester.tap(find.text('إلغاء'));
    await _settle(tester);

    expect(source.entries[9]?.folder, 'تفسير');
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('a failed rename save shows the generic error toast', (
    tester,
  ) async {
    source.failSave = true;
    await pumpScreen(tester);
    await openActions(tester);

    await tester.tap(find.text('إعادة تسمية المجلد'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), 'تدبر');
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ'));
    await _settle(tester);

    expect(source.entries[9]?.folder, 'تفسير');
    expect(find.textContaining('عذرًا، حدث خطأ'), findsOneWidget);
  });

  testWidgets('confirming delete drops the label but keeps the note', (
    tester,
  ) async {
    await pumpScreen(tester);
    await openActions(tester);

    await tester.tap(find.text('حذف المجلد'));
    await _settle(tester);
    expect(
      find.text(
        'ستُزال التسمية من كل العلامات في هذا المجلد، والعلامات نفسها تبقى.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await _settle(tester);

    expect(source.entries[9]?.folder, '');
    expect(source.entries[9]?.note, 'ملاحظة قديمة');
    expect(find.widgetWithText(ActionChip, 'تفسير'), findsNothing);
    expect(find.text('ملاحظة قديمة'), findsOneWidget);
  });

  testWidgets('cancelling the delete confirmation keeps the folder', (
    tester,
  ) async {
    await pumpScreen(tester);
    await openActions(tester);

    await tester.tap(find.text('حذف المجلد'));
    await _settle(tester);
    await tester.tap(find.text('إلغاء'));
    await _settle(tester);

    expect(source.entries[9]?.folder, 'تفسير');
    expect(find.widgetWithText(ActionChip, 'تفسير'), findsOneWidget);
  });

  testWidgets('a failed delete save shows the generic error toast', (
    tester,
  ) async {
    source.failSave = true;
    await pumpScreen(tester);
    await openActions(tester);

    await tester.tap(find.text('حذف المجلد'));
    await _settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await _settle(tester);

    expect(source.entries[9]?.folder, 'تفسير');
    expect(find.textContaining('عذرًا، حدث خطأ'), findsOneWidget);
  });

  testWidgets('dismissing the actions menu changes nothing', (tester) async {
    await pumpScreen(tester);
    await openActions(tester);

    await tester.tapAt(const Offset(8, 8));
    await _settle(tester);

    expect(find.text('إعادة تسمية المجلد'), findsNothing);
    expect(source.entries[9]?.folder, 'تفسير');
  });

  testWidgets('tapping a folder chip opens that folder page', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider<BookmarksCubit>.value(value: bookmarks),
              BlocProvider<BookmarkMetaCubit>.value(value: meta),
            ],
            child: const BookmarksScreen(showMeta: true),
          ),
        ),
        GoRoute(
          path: '/bookmarks/folder',
          builder: (context, state) => Scaffold(
            body: Text('folder:${state.uri.queryParameters['name']}'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(routedAppShell(router: router));
    await _settle(tester);

    await tester.tap(chip());
    await _settle(tester);

    expect(find.text('folder:تفسير'), findsOneWidget);
  });
}

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/library/data/catalog_repository.dart';
import 'package:quran_yahdi/features/library/data/library_catalog.dart';
import 'package:quran_yahdi/features/library/data/pack_downloader.dart';
import 'package:quran_yahdi/features/library/presentation/library_cubit.dart';
import 'package:quran_yahdi/features/library/presentation/library_screen.dart';
import 'package:quran_yahdi/features/library/presentation/library_state.dart';

import 'support/host.dart';

List<Map<String, dynamic>> _fixtureCatalog() => [
  {
    'id': 'f-tafsir',
    'kind': 'tafsir',
    'language': 'ar',
    'titleAr': 'تفسير تجريبي',
    'titleEn': 'Fixture Tafsir',
    'urlTemplate': 'https://127.0.0.1:9/x/{n}.json',
    'fileCount': 2,
    'approxSizeMb': 0.001,
    'version': 'v1',
  },
  {
    'id': 'f-translation',
    'kind': 'translation',
    'language': 'en',
    'titleAr': 'ترجمة تجريبية',
    'titleEn': 'Fixture Translation',
    'sourceUrl': 'https://127.0.0.1:9/x/t.json',
    'approxSizeMb': 0.001,
    'version': '1',
  },
  {
    'id': 'f-hadith',
    'kind': 'hadith',
    'language': 'en',
    'titleAr': 'حديث تجريبي',
    'titleEn': 'Fixture Hadith',
    'sourceUrl': 'https://127.0.0.1:9/x/h.json',
    'approxSizeMb': 0.001,
    'version': '1',
  },
];

InstalledPack _row(String id, String kind, String title) => InstalledPack(
  packId: id,
  kind: kind,
  language: 'ar',
  title: title,
  sizeMb: 0.001,
  version: '1',
  installedAt: DateTime(2026),
);

class _FakeDownloader extends PackDownloader {
  _FakeDownloader(super.db) : super(libraryRootResolver: null);

  List<InstalledPack> rows = const [];
  bool failInstall = false;
  final List<String> uninstalled = [];

  @override
  Future<List<InstalledPack>> installedPacks() async => rows;

  @override
  Future<File> install(
    LibraryPackInfo pack, {
    void Function(int, int)? onProgress,
  }) async {
    if (failInstall) throw PackFailure('boom');
    return File('${Directory.systemTemp.path}/${pack.id}.json');
  }

  @override
  Future<void> uninstall(String packId) async {
    uninstalled.add(packId);
  }
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.test(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 10),
  );

  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<LibraryCubit> pumpLibrary(
    WidgetTester tester,
    _FakeDownloader downloader, {
    Future<List<Map<String, dynamic>>> Function()? loader,
    bool routed = false,
  }) async {
    final cubit = LibraryCubit(
      catalog: CatalogRepository(
        source: BundledCatalogSource(
          loader: loader ?? () async => _fixtureCatalog(),
        ),
      ),
      downloader: downloader,
    );
    addTearDown(cubit.close);
    await cubit.start();

    if (!routed) {
      await tester.pumpWidget(
        BlocProvider<LibraryCubit>.value(
          value: cubit,
          child: appShell(home: const LibraryScreen()),
        ),
      );
    } else {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => BlocProvider<LibraryCubit>.value(
              value: cubit,
              child: const LibraryScreen(),
            ),
          ),
          GoRoute(
            path: '/library/search',
            builder: (context, state) =>
                const Scaffold(body: Center(child: Text('search-pushed'))),
          ),
          GoRoute(
            path: '/library/hadith',
            builder: (context, state) => Scaffold(
              body: Center(child: Text('hadith-pushed ${state.uri}')),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(routedAppShell(router: router));
    }
    await settle(tester);
    return cubit;
  }

  testWidgets('the search action pushes the library search route', (
    tester,
  ) async {
    await pumpLibrary(tester, _FakeDownloader(db), routed: true);

    await tester.tap(find.byTooltip('بحث في الترجمات'));
    await settle(tester);

    expect(find.text('search-pushed'), findsOneWidget);
  });

  testWidgets('a failed catalog load retries back to the pack list', (
    tester,
  ) async {
    var calls = 0;
    await pumpLibrary(
      tester,
      _FakeDownloader(db),
      loader: () async {
        calls++;
        if (calls == 1) throw StateError('catalog down');
        return _fixtureCatalog();
      },
    );

    expect(find.textContaining('عذرًا، حدث خطأ'), findsOneWidget);

    await tester.tap(find.text('أعِد المحاولة'));
    await settle(tester);

    expect(find.text('تفسير تجريبي'), findsOneWidget);
  });

  testWidgets('a failed install strips with retry, and retry installs', (
    tester,
  ) async {
    final downloader = _FakeDownloader(db)..failInstall = true;
    await pumpLibrary(tester, downloader);

    await tester.tap(find.text('تنزيل').first);
    await flush(tester);
    expect(find.textContaining('تعذّر التنزيل'), findsOneWidget);

    downloader.failInstall = false;
    await tester.tap(find.text('أعِد المحاولة'));
    await settle(tester);

    expect(find.text('مثبّت'), findsOneWidget);
    expect(find.textContaining('تعذّر التنزيل'), findsNothing);
  });

  testWidgets('dismissing the failure strip clears the failure mark', (
    tester,
  ) async {
    final downloader = _FakeDownloader(db)..failInstall = true;
    final cubit = await pumpLibrary(tester, downloader);

    await tester.tap(find.text('تنزيل').first);
    await flush(tester);
    expect((cubit.state as LibraryReady).failed, contains('f-tafsir'));

    await tester.tap(find.byIcon(Icons.close));
    await flush(tester);

    expect((cubit.state as LibraryReady).failed, isNot(contains('f-tafsir')));
    expect(find.textContaining('تعذّر التنزيل'), findsNothing);
  });

  testWidgets('cancelling the delete confirmation keeps the pack installed', (
    tester,
  ) async {
    final downloader = _FakeDownloader(db)
      ..rows = [_row('f-tafsir', 'tafsir', 'تفسير تجريبي')];
    await pumpLibrary(tester, downloader);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'إلغاء'));
    await settle(tester);

    expect(find.text('مثبّت'), findsOneWidget);
    expect(downloader.uninstalled, isEmpty);
  });

  testWidgets('confirming the delete uninstalls the pack', (tester) async {
    final downloader = _FakeDownloader(db)
      ..rows = [_row('f-tafsir', 'tafsir', 'تفسير تجريبي')];
    await pumpLibrary(tester, downloader);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await settle(tester);

    expect(downloader.uninstalled, ['f-tafsir']);
    expect(find.text('مثبّت'), findsNothing);
  });

  testWidgets('an orphan pack shows the unavailable subtitle and deletes', (
    tester,
  ) async {
    final downloader = _FakeDownloader(db)
      ..rows = [_row('gone-pack', 'translation', 'حزمة قديمة')];
    await pumpLibrary(tester, downloader);

    await tester.tap(find.text('الترجمات'));
    await settle(tester);

    expect(find.text('حزمة قديمة'), findsOneWidget);
    expect(find.textContaining('مثبتة على جهازك'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await settle(tester);

    expect(downloader.uninstalled, ['gone-pack']);
    expect(find.text('حزمة قديمة'), findsNothing);
  });

  testWidgets('the installed hadith read action pushes the browse route', (
    tester,
  ) async {
    final downloader = _FakeDownloader(db)
      ..rows = [_row('f-hadith', 'hadith', 'حديث تجريبي')];
    await pumpLibrary(tester, downloader, routed: true);

    await tester.tap(find.text('الأحاديث'));
    await settle(tester);
    await tester.tap(find.byTooltip('اقرأ'));
    await settle(tester);

    expect(find.textContaining('pack=f-hadith'), findsOneWidget);
  });
}

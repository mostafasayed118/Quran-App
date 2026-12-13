import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/feelings/data/feelings_repository.dart';
import 'package:quran_yahdi/features/feelings/domain/feeling.dart';
import 'package:quran_yahdi/features/feelings/presentation/verse_detail_cubit.dart';
import 'package:quran_yahdi/features/feelings/presentation/verse_detail_screen.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/uthmani_text_source.dart';

import 'support/host.dart';
import 'support/test_db.dart';

class _StubUthmani implements UthmaniTextSource {
  @override
  Future<Map<int, String>> forSurah(int surahId) async => {};

  @override
  Future<String?> forAyah(int surahId, int ayah) async => null;
}

class _FakeRepo extends FeelingsRepository {
  _FakeRepo(AppDatabase db) : super(db, _StubUthmani(), AyahRepository(db));

  bool loadThrows = false;
  bool saveThrows = false;
  bool saved = false;

  @override
  Future<FeelingVerseView> load(FeelingKey feeling, FeelingVerse verse) async {
    if (loadThrows) throw StateError('load failed');
    return FeelingVerseView(
      feeling: feeling,
      verse: verse,
      fullText: verse.excerpt,
      surahName: 'الرعد',
      juz: 13,
      ayahId: verse.surah * 100 + verse.ayah,
    );
  }

  @override
  Future<bool> isSaved(int ayahId) async => saved;

  @override
  Future<void> save(int ayahId, FeelingKey feeling) async {
    if (saveThrows) throw StateError('save failed');
    saved = true;
  }

  @override
  Future<void> unsave(int ayahId) async {
    saved = false;
  }
}

void main() {
  late AppDatabase db;
  late _FakeRepo repo;

  setUp(() {
    db = newTestDb();
    repo = _FakeRepo(db);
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

  Future<VerseDetailCubit> pumpDetail(WidgetTester tester) async {
    final cubit = VerseDetailCubit(repo, FeelingKey.qalaq, 13, 28);
    addTearDown(cubit.close);
    await cubit.start();
    await tester.pumpWidget(
      BlocProvider<VerseDetailCubit>.value(
        value: cubit,
        child: appShell(home: const VerseDetailScreen()),
      ),
    );
    await settle(tester);
    return cubit;
  }

  testWidgets('a failed load retries into the ready verse', (tester) async {
    repo.loadThrows = true;
    await pumpDetail(tester);
    expect(find.textContaining('عذرًا، حدث خطأ'), findsOneWidget);

    repo.loadThrows = false;
    await tester.tap(find.text('أعِد المحاولة'));
    await settle(tester);

    expect(find.byIcon(Icons.bookmark_border), findsOneWidget);
  });

  testWidgets('a failed save toasts, a later save marks the verse saved', (
    tester,
  ) async {
    await pumpDetail(tester);

    repo.saveThrows = true;
    await tester.tap(find.byIcon(Icons.bookmark_border));
    await flush(tester);
    expect(find.textContaining('عذرًا، حدث خطأ'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await flush(tester);

    repo.saveThrows = false;
    await tester.tap(find.byIcon(Icons.bookmark_border));
    await settle(tester);

    expect(find.text('محفوظة'), findsOneWidget);
    expect(repo.saved, isTrue);
  });

  testWidgets('the share action hands the verse text to the platform', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/share'),
      (call) async {
        calls.add(call);
        return 'dismissed';
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/share'),
        null,
      ),
    );

    await pumpDetail(tester);
    await tester.tap(find.byIcon(Icons.share));
    await flush(tester);

    expect(calls, hasLength(1));
    expect(calls.single.method, 'share');
    final args = calls.single.arguments as Map<dynamic, dynamic>;
    expect(args['text'] as String, contains('الرعد'));
  });

  testWidgets('the copy action writes the clipboard and confirms', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await pumpDetail(tester);
    await tester.tap(find.byIcon(Icons.content_copy));
    await flush(tester);

    final setData = calls.where((c) => c.method == 'Clipboard.setData');
    expect(setData, hasLength(1));
    final args = setData.single.arguments as Map<dynamic, dynamic>;
    expect((args['text'] as String), contains('الرعد'));
    expect(find.text('تم النسخ'), findsOneWidget);
  });
}

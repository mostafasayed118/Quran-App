import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/backup/data/backup_service.dart';
import 'package:quran_yahdi/features/backup/domain/backup_models.dart';
import 'package:quran_yahdi/features/backup/presentation/backup_cubit.dart';
import 'package:quran_yahdi/features/backup/presentation/backup_platform.dart';
import 'package:quran_yahdi/features/backup/presentation/backup_section.dart';

import 'support/host.dart';
import 'support/test_db.dart';

final _doc = BackupDocument(
  exportedAt: DateTime(2026, 1, 1),
  schemaVersion: 2,
  data: const BackupData(
    bookmarks: [],
    lastReadAyahId: null,
    khatma: [],
    prayerLog: [],
    tasbih: null,
    settings: {},
  ),
);

const _fullSummary = BackupSummary(
  newBookmarks: 2,
  mergedPrayerDays: 4,
  planReplaced: true,
  tasbihCountDelta: 3,
  tasbihChanged: true,
  lastReadChanged: true,
  settingsKeysApplied: 5,
  rejectedEntries: 7,
  skippedSettingsDocuments: 6,
  newSavedFeelingVerses: 3,
);

class _DialogService extends BackupService {
  _DialogService(AppDatabase db) : super(db: db, reschedule: () async {});

  final decodeQueue = <BackupDecodeResult>[];
  int decodeCalls = 0;
  int exportCalls = 0;
  String? lastPassphrase;

  @override
  Future<BackupDecodeResult> decodeImport(
    Uint8List bytes, {
    String? passphrase,
  }) async {
    decodeCalls++;
    lastPassphrase = passphrase;
    return decodeQueue.removeAt(0);
  }

  @override
  Future<BackupSummary> preview(BackupDocument document) async => _fullSummary;

  @override
  Future<String> exportJson() async {
    exportCalls++;
    return '{}';
  }

  @override
  Future<String> encryptForExport(String json, String passphrase) async =>
      'encrypted-envelope';
}

BackupDecodeSuccess _success() =>
    BackupDecodeSuccess(document: _doc, skippedEntries: 0);

const _encryptedFailure = BackupDecodeFailure(
  BackupDecodeFailureReason.encrypted,
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late AppDatabase db;
  late _DialogService service;

  setUp(() {
    db = newTestDb();
    service = _DialogService(db);
  });

  tearDown(() async => db.close());

  Future<void> pumpSection(
    WidgetTester tester, {
    BackupPickBytes? pickBytes,
    BackupShareJson? shareJson,
  }) async {
    final cubit = BackupCubit(
      service: service,
      pickBytes: pickBytes ?? () async => null,
      shareJson: shareJson,
    );
    addTearDown(cubit.close);
    await pumpAppHost(
      tester,
      wrap: (app) => BlocProvider<BackupCubit>.value(value: cubit, child: app),
      home: const Scaffold(body: BackupSection()),
      settle: false,
    );
    await _settle(tester);
  }

  testWidgets('the preview lists every change kind the merge would make', (
    tester,
  ) async {
    service.decodeQueue.add(_success());
    await pumpSection(tester, pickBytes: () async => Uint8List.fromList([1]));

    await tester.tap(find.text('استيراد البيانات'));
    await _settle(tester);

    expect(find.text('مراجعة الاستيراد'), findsOneWidget);
    expect(find.text('٢ علامة جديدة'), findsOneWidget);
    expect(find.text('٣ آية مشاعر جديدة'), findsOneWidget);
    expect(find.text('سيُحدَّث موضع القراءة'), findsOneWidget);
    expect(find.text('٤ يوم عبادات'), findsOneWidget);
    expect(find.text('سيُحدَّث تقدّم الورد'), findsOneWidget);
    expect(find.text('ستُدمج بيانات المسبحة'), findsOneWidget);
    expect(find.text('٥ إعداد'), findsOneWidget);
    expect(find.text('تم تخطي ٦ مستندًا غير صالح'), findsOneWidget);
    expect(find.text('تم تجاهل ٧ عنصرًا غير صالح'), findsOneWidget);

    await tester.tap(find.text('إلغاء'));
    await _settle(tester);
    expect(find.text('مراجعة الاستيراد'), findsNothing);
  });

  testWidgets('the export dialog blocks an empty passphrase inline', (
    tester,
  ) async {
    await pumpSection(tester);

    await tester.tap(find.text('تصدير مشفّر').first);
    await _settle(tester);
    await tester.tap(find.text('استعادة'));
    await _settle(tester);

    expect(find.text('عبارة المرور مطلوبة'), findsOneWidget);
    expect(find.text('تصدير مشفّر'), findsWidgets);
  });

  testWidgets('the export dialog blocks a short passphrase inline', (
    tester,
  ) async {
    await pumpSection(tester);

    await tester.tap(find.text('تصدير مشفّر').first);
    await _settle(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'عبارة مرور التشفير'),
      'قصيرة',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'تأكيد عبارة المرور'),
      'قصيرة',
    );
    await tester.tap(find.text('استعادة'));
    await _settle(tester);

    expect(find.textContaining('عبارة المرور قصيرة'), findsOneWidget);
  });

  testWidgets('the export dialog blocks a mismatched confirmation', (
    tester,
  ) async {
    await pumpSection(tester);

    await tester.tap(find.text('تصدير مشفّر').first);
    await _settle(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'عبارة مرور التشفير'),
      'long-enough-passphrase',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'تأكيد عبارة المرور'),
      'different-passphrase',
    );
    await tester.tap(find.text('استعادة'));
    await _settle(tester);

    expect(find.text('عبارتا المرور غير متطابقتين'), findsOneWidget);
  });

  testWidgets('matching passphrases export the encrypted envelope', (
    tester,
  ) async {
    String? shared;
    await pumpSection(tester, shareJson: (json) async => shared = json);

    await tester.tap(find.text('تصدير مشفّر').first);
    await _settle(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'عبارة مرور التشفير'),
      'long-enough-passphrase',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'تأكيد عبارة المرور'),
      'long-enough-passphrase',
    );
    await tester.tap(find.text('استعادة'));
    await _settle(tester);

    expect(shared, 'encrypted-envelope');
    expect(service.exportCalls, 1);
  });

  testWidgets('cancelling the export dialog shares nothing', (tester) async {
    var shares = 0;
    await pumpSection(tester, shareJson: (_) async => shares++);

    await tester.tap(find.text('تصدير مشفّر').first);
    await _settle(tester);
    await tester.tap(find.text('إلغاء'));
    await _settle(tester);

    expect(shares, 0);
    expect(service.exportCalls, 0);
  });

  testWidgets('an empty import passphrase submit keeps the prompt open', (
    tester,
  ) async {
    service.decodeQueue.add(_encryptedFailure);
    await pumpSection(tester, pickBytes: () async => Uint8List.fromList([1]));

    await tester.tap(find.text('استيراد البيانات'));
    await _settle(tester);
    expect(find.text('هذه النسخة مشفّرة'), findsOneWidget);

    await tester.tap(find.text('استعادة'));
    await _settle(tester);

    expect(find.text('هذه النسخة مشفّرة'), findsOneWidget);
    expect(service.decodeCalls, 1);
  });

  testWidgets('a correct import passphrase reaches the preview dialog', (
    tester,
  ) async {
    service.decodeQueue.add(_encryptedFailure);
    service.decodeQueue.add(_success());
    await pumpSection(tester, pickBytes: () async => Uint8List.fromList([1]));

    await tester.tap(find.text('استيراد البيانات'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), 'right-passphrase');
    await tester.tap(find.text('استعادة'));
    await _settle(tester);

    expect(service.lastPassphrase, 'right-passphrase');
    expect(find.text('مراجعة الاستيراد'), findsOneWidget);

    await tester.tap(find.text('إلغاء'));
    await _settle(tester);
    expect(find.text('مراجعة الاستيراد'), findsNothing);
  });

  testWidgets('a wrong import passphrase lands on the import failure copy', (
    tester,
  ) async {
    service.decodeQueue.add(_encryptedFailure);
    service.decodeQueue.add(_encryptedFailure);
    await pumpSection(tester, pickBytes: () async => Uint8List.fromList([1]));

    await tester.tap(find.text('استيراد البيانات'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), 'wrong-passphrase');
    await tester.tap(find.text('استعادة'));
    await _settle(tester);

    expect(find.text('تعذّر استيراد البيانات'), findsOneWidget);
    expect(find.text('هذه النسخة مشفّرة'), findsNothing);
  });

  testWidgets('cancelling the import prompt drops the pending file', (
    tester,
  ) async {
    service.decodeQueue.add(_encryptedFailure);
    await pumpSection(tester, pickBytes: () async => Uint8List.fromList([1]));

    await tester.tap(find.text('استيراد البيانات'));
    await _settle(tester);
    await tester.tap(find.text('إلغاء'));
    await _settle(tester);

    expect(find.text('هذه النسخة مشفّرة'), findsNothing);
    expect(service.decodeCalls, 1);
    expect(find.text('تعذّر استيراد البيانات'), findsNothing);
  });

  testWidgets('declining the plaintext warning shares nothing', (tester) async {
    var shares = 0;
    await pumpSection(tester, shareJson: (_) async => shares++);

    await tester.tap(find.text('تصدير البيانات'));
    await _settle(tester);
    expect(find.text('تصدير غير مشفّر؟'), findsOneWidget);

    await tester.tap(find.text('إلغاء'));
    await _settle(tester);

    expect(shares, 0);
    expect(service.exportCalls, 0);
  });
}

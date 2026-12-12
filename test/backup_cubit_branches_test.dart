import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/backup/data/backup_io.dart';
import 'package:quran_yahdi/features/backup/data/backup_service.dart';
import 'package:quran_yahdi/features/backup/domain/backup_models.dart';
import 'package:quran_yahdi/features/backup/presentation/backup_cubit.dart';
import 'package:quran_yahdi/features/backup/presentation/backup_platform.dart';
import 'package:quran_yahdi/features/backup/presentation/backup_state.dart';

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

const _summary = BackupSummary(
  newBookmarks: 1,
  mergedPrayerDays: 0,
  planReplaced: false,
  tasbihCountDelta: 0,
  tasbihChanged: false,
  lastReadChanged: false,
  settingsKeysApplied: 0,
);

class _BranchService extends BackupService {
  _BranchService(AppDatabase db) : super(db: db, reschedule: () async {});

  final decodeQueue = <BackupDecodeResult>[];
  Object? decodeError;
  Object? previewError;
  Object? applyError;
  Object? exportError;
  Object? encryptError;
  bool exceeds = false;
  int maxBytes = 1 << 20;
  int exportCalls = 0;
  int decodeCalls = 0;
  int previewCalls = 0;
  int applyCalls = 0;

  @override
  int get maxImportBytes => maxBytes;

  @override
  Future<BackupDecodeResult> decodeImport(
    Uint8List bytes, {
    String? passphrase,
  }) async {
    decodeCalls++;
    if (decodeError != null) throw decodeError!;
    return decodeQueue.removeAt(0);
  }

  @override
  Future<BackupSummary> preview(BackupDocument document) async {
    previewCalls++;
    if (previewError != null) throw previewError!;
    return _summary;
  }

  @override
  Future<BackupOutcome> apply(BackupDocument document) async {
    applyCalls++;
    if (applyError != null) throw applyError!;
    return const BackupOutcome(summary: _summary, rescheduled: false);
  }

  @override
  Future<String> exportJson() async {
    exportCalls++;
    if (exportError != null) throw exportError!;
    return '{}';
  }

  @override
  Future<String> encryptForExport(String json, String passphrase) async {
    if (encryptError != null) throw encryptError!;
    return 'encrypted-json';
  }

  @override
  Future<bool> exceedsLimit(String text) async => exceeds;
}

BackupDecodeSuccess _success() =>
    BackupDecodeSuccess(document: _doc, skippedEntries: 0);

const _encryptedFailure = BackupDecodeFailure(
  BackupDecodeFailureReason.encrypted,
);

void main() {
  late AppDatabase db;
  late _BranchService service;

  setUp(() {
    db = newTestDb();
    service = _BranchService(db);
  });

  tearDown(() async => db.close());

  BackupCubit cubitWith({
    Future<Uint8List?> Function()? pick,
    void Function(String)? onShare,
  }) {
    final cubit = BackupCubit(
      service: service,
      pickBytes: pick ?? () async => Uint8List.fromList([1, 2, 3]),
      shareJson: (json) async => onShare?.call(json),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  Future<void> reachPassphraseRequired(BackupCubit cubit) async {
    service.decodeQueue.add(_encryptedFailure);
    await cubit.importFromFile();
    expect(cubit.state, isA<BackupPassphraseRequired>());
  }

  test('an oversize pick is refused before any decode runs', () async {
    service.maxBytes = 2;
    final cubit = cubitWith();

    await cubit.importFromFile();

    expect(cubit.state, isA<BackupInvalidFile>());
    expect(service.decodeCalls, 0);
  });

  test('a non-encrypted decode failure shows the invalid-file state', () async {
    service.decodeQueue.add(
      const BackupDecodeFailure(BackupDecodeFailureReason.malformed),
    );
    final cubit = cubitWith();

    await cubit.importFromFile();

    expect(cubit.state, isA<BackupInvalidFile>());
    expect(service.previewCalls, 0);
  });

  test('a picker that throws BackupTooLarge shows invalid-file', () async {
    final cubit = cubitWith(pick: () async => throw const BackupTooLarge());

    await cubit.importFromFile();

    expect(cubit.state, isA<BackupInvalidFile>());
  });

  test('a picker that throws anything else shows an import failure', () async {
    final cubit = cubitWith(pick: () async => throw StateError('io down'));

    await cubit.importFromFile();

    final state = cubit.state as BackupFailed;
    expect(state.duringExport, isFalse);
    expect(state.tooLarge, isFalse);
  });

  test('a decode that throws shows an import failure', () async {
    service.decodeError = StateError('worker exploded');
    final cubit = cubitWith();

    await cubit.importFromFile();

    final state = cubit.state as BackupFailed;
    expect(state.duringExport, isFalse);
  });

  test(
    'a wrong import passphrase fails and clears the pending bytes',
    () async {
      final cubit = cubitWith();
      await reachPassphraseRequired(cubit);
      service.decodeQueue.add(_encryptedFailure);

      await cubit.submitImportPassphrase('wrong-passphrase');

      final state = cubit.state as BackupFailed;
      expect(state.duringExport, isFalse);
      // Pending bytes are gone: a second submit is a no-op.
      await cubit.submitImportPassphrase('right-passphrase');
      expect(service.decodeCalls, 2);
      expect(cubit.state, isA<BackupFailed>());
    },
  );

  test('a non-encrypted failure after the prompt shows invalid-file', () async {
    final cubit = cubitWith();
    await reachPassphraseRequired(cubit);
    service.decodeQueue.add(
      const BackupDecodeFailure(BackupDecodeFailureReason.malformed),
    );

    await cubit.submitImportPassphrase('some-passphrase');

    expect(cubit.state, isA<BackupInvalidFile>());
  });

  test('a correct import passphrase reaches the merge preview', () async {
    final cubit = cubitWith();
    await reachPassphraseRequired(cubit);
    service.decodeQueue.add(_success());

    await cubit.submitImportPassphrase('right-passphrase');

    final state = cubit.state as BackupPreviewReady;
    expect(state.document, same(_doc));
    expect(state.summary.newBookmarks, 1);
  });

  test(
    'a decode throw during passphrase submit shows import failure',
    () async {
      final cubit = cubitWith();
      await reachPassphraseRequired(cubit);
      service.decodeError = StateError('boom');

      await cubit.submitImportPassphrase('right-passphrase');

      final state = cubit.state as BackupFailed;
      expect(state.duringExport, isFalse);
    },
  );

  test('submit with nothing pending changes nothing', () async {
    final cubit = cubitWith();

    await cubit.submitImportPassphrase('whatever-passphrase');

    expect(cubit.state, isA<BackupIdle>());
    expect(service.decodeCalls, 0);
  });

  test(
    'cancelling the encrypted prompt returns to idle and drops bytes',
    () async {
      final cubit = cubitWith();
      await reachPassphraseRequired(cubit);

      cubit.cancelEncryptedImport();
      expect(cubit.state, isA<BackupIdle>());

      await cubit.submitImportPassphrase('right-passphrase');
      expect(service.decodeCalls, 1);
    },
  );

  test('cancelling with nothing pending keeps the idle state', () async {
    final cubit = cubitWith();

    cubit.cancelEncryptedImport();

    expect(cubit.state, isA<BackupIdle>());
  });

  test(
    'a short export passphrase fails fast without touching the service',
    () async {
      final cubit = cubitWith();

      await cubit.exportEncrypted('short');

      final state = cubit.state as BackupFailed;
      expect(state.duringExport, isTrue);
      expect(service.exportCalls, 0);
    },
  );

  test(
    'an empty export passphrase fails fast without touching the service',
    () async {
      final cubit = cubitWith();

      await cubit.exportEncrypted('');

      expect(cubit.state, isA<BackupFailed>());
      expect(service.exportCalls, 0);
    },
  );

  test(
    'an encrypted export that cannot fit reports the too-large copy',
    () async {
      service.exportError = const BackupExportTooLarge();
      final cubit = cubitWith();

      await cubit.exportEncrypted('long-enough-passphrase');

      final state = cubit.state as BackupFailed;
      expect(state.duringExport, isTrue);
      expect(state.tooLarge, isTrue);
    },
  );

  test(
    'a generic failure inside encrypted export reports export failure',
    () async {
      service.encryptError = StateError('argon unavailable');
      final cubit = cubitWith();

      await cubit.exportEncrypted('long-enough-passphrase');

      final state = cubit.state as BackupFailed;
      expect(state.duringExport, isTrue);
      expect(state.tooLarge, isFalse);
    },
  );

  test(
    'a busy import blocks a competing export until the pick settles',
    () async {
      final gate = Completer<Uint8List?>();
      final cubit = cubitWith(pick: () => gate.future);

      final importing = cubit.importFromFile();
      await cubit.export();

      expect(service.exportCalls, 0);
      expect((cubit.state as BackupIdle).busy, isTrue);

      gate.complete(null);
      await importing;
      expect(cubit.state, isA<BackupIdle>());
    },
  );

  test('confirm with no preview pending writes nothing', () async {
    final cubit = cubitWith();

    await cubit.confirmImport();

    expect(service.applyCalls, 0);
    expect(cubit.state, isA<BackupIdle>());
  });

  test('a failed apply after preview reports an import failure', () async {
    final cubit = cubitWith();
    service.decodeQueue.add(_success());
    await cubit.importFromFile();
    expect(cubit.state, isA<BackupPreviewReady>());

    service.applyError = StateError('tx rolled back');
    await cubit.confirmImport();

    final state = cubit.state as BackupFailed;
    expect(state.duringExport, isFalse);
    expect(service.applyCalls, 1);
  });

  test('cancelling the preview returns to idle without applying', () async {
    final cubit = cubitWith();
    service.decodeQueue.add(_success());
    await cubit.importFromFile();

    cubit.cancelPreview();

    expect(cubit.state, isA<BackupIdle>());
    expect(service.applyCalls, 0);
  });

  test('cancelling the preview outside a preview keeps the state', () async {
    final cubit = cubitWith();

    cubit.cancelPreview();

    expect(cubit.state, isA<BackupIdle>());
  });

  test('acknowledge clears a terminal failure back to idle', () async {
    final cubit = cubitWith(pick: () async => throw StateError('io down'));
    await cubit.importFromFile();
    expect(cubit.state, isA<BackupFailed>());

    cubit.acknowledge();

    expect(cubit.state, isA<BackupIdle>());
  });

  test('acknowledge from idle keeps the idle state', () async {
    final cubit = cubitWith();

    cubit.acknowledge();

    expect(cubit.state, isA<BackupIdle>());
  });
}

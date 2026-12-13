import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/features/backup/data/backup_codec.dart';
import 'package:quran_yahdi/features/backup/data/backup_crypto.dart';
import 'package:quran_yahdi/features/backup/data/backup_io.dart';

String _rawDocument() => encode(
  BackupDocument(
    exportedAt: DateTime.utc(2026, 10, 22),
    schemaVersion: 2,
    data: const BackupData(
      bookmarks: [],
      lastReadAyahId: null,
      khatma: [],
      prayerLog: [],
      tasbih: null,
      settings: {'selected_city': '{"id":"cairo"}'},
    ),
  ),
);

void main() {
  test('the isolate encrypt wrapper round-trips through decode', () async {
    final raw = _rawDocument();

    final envelope = await encryptBackupJsonInIsolate(raw, 'passphrase');

    expect(isEncryptedBackupEnvelope(envelope), isTrue);
    expect(envelope, isNot(raw));

    final result = await decodeBackup(
      Uint8List.fromList(utf8.encode(envelope)),
      passphrase: 'passphrase',
    );

    expect(result, isA<BackupDecodeSuccess>());
    final success = result as BackupDecodeSuccess;
    expect(success.document.data.settings['selected_city'], '{"id":"cairo"}');
  });

  test(
    'the wrapper envelope rejects a wrong passphrase as encrypted',
    () async {
      final envelope = await encryptBackupJsonInIsolate(
        _rawDocument(),
        'right',
      );

      final result = await decodeBackup(
        Uint8List.fromList(utf8.encode(envelope)),
        passphrase: 'wrong',
      );

      expect(result, isA<BackupDecodeFailure>());
      expect(
        (result as BackupDecodeFailure).reason,
        BackupDecodeFailureReason.encrypted,
      );
    },
  );
}

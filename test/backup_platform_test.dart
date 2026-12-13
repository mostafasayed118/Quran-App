import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/features/backup/data/backup_codec.dart';
import 'package:quran_yahdi/features/backup/presentation/backup_platform.dart';
import 'package:share_plus/share_plus.dart';

/// A scripted [PlatformFile]: either backed by a real temp file (so the
/// byte-length probe and the reads hit the filesystem) or fully in-memory
/// (reported length and stream chunks under test control).
final class FakePlatformFile extends PlatformFile {
  FakePlatformFile.fromPath(String path) : this(path: path);

  FakePlatformFile.inMemory({
    Uint8List? bytes,
    int? Function()? lengthSync,
    List<Uint8List>? chunks,
  }) : this(bytes: bytes, lengthSync: lengthSync, chunks: chunks);

  FakePlatformFile({
    String? path,
    Uint8List? bytes,
    int? Function()? lengthSync,
    List<Uint8List>? chunks,
  }) : _path = path,
       _bytes = bytes,
       _lengthSync = lengthSync,
       _chunks = chunks;

  final String? _path;
  final Uint8List? _bytes;
  final int? Function()? _lengthSync;
  final List<Uint8List>? _chunks;

  bool readAsBytesCalled = false;

  @override
  String get name => 'backup.json';

  @override
  Uri get uri =>
      _path != null ? Uri.file(_path) : Uri.parse('memory://backup.json');

  @override
  XFile get xFile => throw UnimplementedError('not used by backup_platform');

  @override
  int? lengthSync() {
    if (_lengthSync != null) return _lengthSync();
    if (_path != null && _bytes == null) return File(_path).lengthSync();
    return _bytes?.length;
  }

  @override
  Future<int?> length() async => lengthSync();

  @override
  Future<Uint8List> readAsBytes() async {
    readAsBytesCalled = true;
    if (_path != null && _bytes == null) return File(_path).readAsBytes();
    return _bytes!;
  }

  @override
  Stream<Uint8List> readAsByteStream() async* {
    if (_path != null && _chunks == null && _bytes == null) {
      await for (final chunk in File(_path).openRead()) {
        yield Uint8List.fromList(chunk);
      }
      return;
    }
    for (final chunk in _chunks ?? <Uint8List>[_bytes!]) {
      yield chunk;
    }
  }
}

void main() {
  group('pickBackupBytes', () {
    test('a cancelled picker returns null', () async {
      final result = await pickBackupBytes(picker: () async => null);
      expect(result, isNull);
    });

    test('a small picked file is read by its reported path', () async {
      final dir = await Directory.systemTemp.createTemp('backup_pick_');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/backup.json')
        ..writeAsStringSync('{"v":1}');
      final picked = FakePlatformFile.fromPath(file.path);

      final result = await pickBackupBytes(picker: () async => picked);

      expect(String.fromCharCodes(result!), '{"v":1}');
      expect(picked.readAsBytesCalled, isTrue);
    });

    test('an over-limit reported length is refused before any read', () async {
      final picked = FakePlatformFile.inMemory(
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
        lengthSync: () => kBackupMaxBytes + 1,
      );

      await expectLater(
        pickBackupBytes(picker: () async => picked),
        throwsA(isA<BackupTooLarge>()),
      );
      expect(picked.readAsBytesCalled, isFalse);
    });

    test(
      'an unreadable path falls back to the reported length, then reads',
      () async {
        // The path does not exist: the length probe fails with a
        // FileSystemException and the picker's reported length takes over.
        final picked = FakePlatformFile(
          path: '${Directory.systemTemp.path}/quran_no_such_backup_file.json',
          bytes: Uint8List.fromList('{"v":2}'.codeUnits),
          lengthSync: () => 7,
        );

        final result = await pickBackupBytes(picker: () async => picked);

        expect(String.fromCharCodes(result!), '{"v":2}');
      },
    );

    test('an unknown length streams the file in bounded chunks', () async {
      final picked = FakePlatformFile.inMemory(
        lengthSync: () => null,
        chunks: <Uint8List>[
          Uint8List.fromList('{"a"'.codeUnits),
          Uint8List.fromList(':1}'.codeUnits),
        ],
      );

      final result = await pickBackupBytes(picker: () async => picked);

      expect(String.fromCharCodes(result!), '{"a":1}');
    });

    test('a streamed file that grows past the limit is refused', () async {
      final picked = FakePlatformFile.inMemory(
        lengthSync: () => null,
        chunks: <Uint8List>[Uint8List(kBackupMaxBytes), Uint8List(1)],
      );

      await expectLater(
        pickBackupBytes(picker: () async => picked),
        throwsA(isA<BackupTooLarge>()),
      );
    });
  });

  group('shareBackupJson', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('backup_share_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    Future<void> share(String json, Future<void> Function(List<XFile>) fn) =>
        shareBackupJson(
          json,
          directoryResolver: () async => tempDir,
          shareFiles: fn,
        );

    test(
      'writes the document, shares it, then deletes the temp file',
      () async {
        List<XFile>? shared;
        String? sharedContent;

        await share('{"v":3}', (files) async {
          shared = files;
          sharedContent = await File(files.single.path).readAsString();
        });

        expect(shared, hasLength(1));
        expect(sharedContent, '{"v":3}');
        final name = shared!.single.name;
        expect(name, startsWith('quran_yahdi_backup_'));
        expect(name, endsWith('.json'));
        expect(await File(shared!.single.path).exists(), isFalse);
      },
    );

    test('the temp file is deleted even when the share step fails', () async {
      String? sharedPath;
      await expectLater(
        share('{"v":4}', (files) async {
          sharedPath = files.single.path;
          throw StateError('sheet dismissed');
        }),
        throwsStateError,
      );

      expect(await File(sharedPath!).exists(), isFalse);
    });

    test('a cleanup failure after sharing fails nothing', () async {
      await share('{"v":5}', (files) async {
        // The sheet consumed the file already; the trailing delete fails
        // with a FileSystemException that must be swallowed.
        await File(files.single.path).delete();
      });
    });
  });
}

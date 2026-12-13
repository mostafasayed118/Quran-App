import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/db/connection.dart';
import 'package:quran_yahdi/core/db/content_version.dart';
import 'package:quran_yahdi/core/db/search_index.dart';
import 'package:quran_yahdi/core/db/settings_store.dart';

class _SupportPathProvider extends PathProviderPlatform {
  _SupportPathProvider(this.path);

  final String path;

  @override
  Future<String?> getApplicationSupportPath() async => path;
}

/// Creates the on-disk database the production opener will find, with the
/// given content stamp, then closes it so the production path can reopen it.
Future<File> _seedFileOnDisk(
  Directory supportDir, {
  required int contentVersion,
  bool blockSearchStamp = false,
}) async {
  final file = File(
    '${supportDir.path}${Platform.pathSeparator}quran_yahdi.sqlite',
  );
  final db = AppDatabase(NativeDatabase(file));
  await SettingsStore(db).write(kContentVersionKey, '$contentVersion');
  if (blockSearchStamp) {
    // The rebuild stamps its two settings keys inside the build transaction;
    // aborting those writes makes the build fail after the rows are in,
    // which is exactly the failure the boot path must swallow.
    await db.customStatement(
      "CREATE TRIGGER block_search_stamp BEFORE INSERT ON settings_table "
      "WHEN NEW.key IN ('$kSearchIndexVersionKey', '$kSearchIndexContentKey') "
      "BEGIN SELECT RAISE(ABORT, 'blocked stamp write'); END",
    );
  }
  await db.close();
  return file;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory supportDir;

  setUp(() async {
    supportDir = await Directory.systemTemp.createTemp('qy_db_open');
    PathProviderPlatform.instance = _SupportPathProvider(supportDir.path);
  });

  tearDown(() async {
    await supportDir.delete(recursive: true);
  });

  test(
    'a stale on-disk database is re-seeded from the bundled asset',
    () async {
      await _seedFileOnDisk(supportDir, contentVersion: 0);

      final db = AppDatabase(await openAppDatabase());
      addTearDown(db.close);

      expect(await db.installedContentVersion(), kContentVersion);
      final seedTmp = File(
        '${supportDir.path}${Platform.pathSeparator}quran_yahdi.seed.tmp',
      );
      expect(seedTmp.existsSync(), isFalse);
    },
  );

  test('a search-index failure never blocks the production open', () async {
    await _seedFileOnDisk(
      supportDir,
      contentVersion: kContentVersion,
      blockSearchStamp: true,
    );

    final db = AppDatabase(await openAppDatabase());
    addTearDown(db.close);

    // The open itself is the contract: it completed fail-open even though
    // the derived index rebuild could not stamp its result.
    expect(await db.installedContentVersion(), kContentVersion);
  });
}

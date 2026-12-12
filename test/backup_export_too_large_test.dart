import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/backup/data/backup_io.dart';
import 'package:quran_yahdi/features/backup/data/backup_service.dart';
import 'package:quran_yahdi/features/backup/presentation/backup_cubit.dart';
import 'package:quran_yahdi/features/backup/presentation/backup_state.dart';

import 'support/test_db.dart';

void main() {
  test('export refuses a corpus that cannot fit the cap', () async {
    final db = newTestDb();
    addTearDown(db.close);
    // 195,000 prayer days: at the 88-byte minimum encoded row the corpus
    // alone exceeds the 16 MiB cap, so the service must refuse instead of
    // returning a payload its own importer would reject.
    final firstDay = DateTime(2000, 1, 1);
    await db.batch((batch) {
      for (var i = 0; i < 195000; i++) {
        batch.insert(
          db.prayerLog,
          PrayerLogCompanion.insert(
            day: firstDay.add(Duration(days: i)),
            fajr: const Value(true),
          ),
        );
      }
    });
    final service = BackupService(db: db, reschedule: () async {});

    await expectLater(service.exportJson(), throwsA(anything));
    expect(kBackupMaxBytes, 16 * 1024 * 1024);
  });

  test('cubit maps a refused export to the too-large failure', () async {
    final db = newTestDb();
    addTearDown(db.close);
    var shared = 0;
    final cubit = BackupCubit(
      service: _TooLargeService(db: db),
      shareJson: (_) async => shared++,
    );
    addTearDown(cubit.close);

    await cubit.export();

    expect(shared, 0);
    expect(cubit.state, isA<BackupFailed>());
    final failed = cubit.state as BackupFailed;
    expect(failed.duringExport, isTrue);
    expect(failed.tooLarge, isTrue);
  });
}

class _TooLargeService extends BackupService {
  _TooLargeService({required super.db}) : super(reschedule: () async {});

  @override
  Future<String> exportJson() async => throw const BackupExportTooLarge();
}

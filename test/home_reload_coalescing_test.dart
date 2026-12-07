// F05 (2026-12-07 audit): resume / didPopNext / return-to-home each fire
// reload() unconditionally, so one background trip could stack several full
// adhan + DB fan-outs. Overlapping reloads must coalesce into at most one
// rerun while the first is in flight.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/home/presentation/home_cubit.dart';
import 'package:quran_yahdi/features/prayer/data/city_repository.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/ayah_source.dart';
import 'package:quran_yahdi/features/quran/data/last_read_source.dart';

import 'support/fake_prayer_time_service.dart';
import 'support/fakes.dart';
import 'support/test_db.dart';

/// Gates every last-read load so the test controls when a reload finishes.
class _GatedLastRead implements LastReadSource {
  final List<Completer<int?>> gates = <Completer<int?>>[];
  int loadCalls = 0;

  @override
  Future<int?> loadAyahId() {
    loadCalls++;
    final gate = Completer<int?>();
    gates.add(gate);
    return gate.future;
  }

  @override
  Future<void> saveAyahId(int ayahId) async {}

  void releaseNext() => gates.removeAt(0).complete(null);
}

class _UnusedAyahs implements AyahSource {
  @override
  Future<Ayah?> ayahById(int ayahId) => throw UnimplementedError();

  @override
  Future<List<Ayah>> ayahsForRange(int surahId, int fromAyah, int toAyah) =>
      throw UnimplementedError();

  @override
  Future<Surah?> surahById(int surahId) => throw UnimplementedError();

  @override
  Future<List<Ayah>> surahAyahs(int surahId) => throw UnimplementedError();

  @override
  Future<Ayah?> ayahBySurahAndNumber(int surahId, int numberInSurah) =>
      throw UnimplementedError();

  @override
  Future<void> toggleBookmark(int ayahId) => throw UnimplementedError();

  @override
  Future<void> deleteBookmark(int ayahId) async {}

  @override
  Stream<List<BookmarkEntry>> watchBookmarkEntries() =>
      throw UnimplementedError();

  @override
  Stream<Set<int>> watchBookmarkedIds() => throw UnimplementedError();
}

void main() {
  test('overlapping reloads run one extra load, never one per call', () async {
    final db = newTestDb();
    final city = CityRepository(
      db: db,
      loader: () async => [cairoCity.toJson()],
    );
    await city.select(cairoCity);
    final lastRead = _GatedLastRead();
    final cubit = HomeCubit(
      lastRead: lastRead,
      ayahs: _UnusedAyahs(),
      prayer: FakePrayerTimeService(),
      city: city,
    );
    addTearDown(cubit.close);

    final first = cubit.reload();
    await pumpEventQueue();
    expect(lastRead.loadCalls, 1);

    final second = cubit.reload();
    final third = cubit.reload();
    expect(lastRead.loadCalls, 1, reason: 'no concurrent second load');

    lastRead.releaseNext();
    await pumpEventQueue();
    expect(
      lastRead.loadCalls,
      2,
      reason: 'the three calls coalesce to one rerun',
    );

    lastRead.releaseNext();
    await Future.wait([first, second, third]);
  });
}

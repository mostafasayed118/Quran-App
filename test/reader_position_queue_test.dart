// F04 (2026-12-07 audit): onVisibleAyah was fire-and-forget, so overlapping
// reports could persist out of order and regress the stored last-read
// position to an older verse. The writes must be serialized, latest wins.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart'
    show BookmarkEntry;
import 'package:quran_yahdi/features/quran/data/ayah_source.dart';
import 'package:quran_yahdi/features/quran/data/last_read_source.dart';
import 'package:quran_yahdi/features/quran/presentation/reader/reader_cubit.dart';

/// Last-read seam whose writes complete only when the test says so.
class _ControlledLastRead implements LastReadSource {
  final List<Completer<void>> _pending = <Completer<void>>[];
  final List<int> issued = <int>[];
  int? stored;

  @override
  Future<void> saveAyahId(int ayahId) {
    issued.add(ayahId);
    final completer = Completer<void>();
    _pending.add(completer);
    return completer.future.then((_) => stored = ayahId);
  }

  @override
  Future<int?> loadAyahId() async => stored;

  void completeNext() {
    _pending.removeAt(0).complete();
  }
}

class _Ayahs implements AyahSource {
  static const Ayah _first = Ayah(
    id: 1,
    surahId: 1,
    numberInSurah: 1,
    juz: 1,
    page: 1,
    textUthmani: 'بسم الله الرحمن الرحيم',
    textImlaei: 'بسم الله الرحمن الرحيم',
    sajda: false,
  );

  static const Ayah _second = Ayah(
    id: 2,
    surahId: 1,
    numberInSurah: 2,
    juz: 1,
    page: 1,
    textUthmani: 'الحمد لله رب العالمين',
    textImlaei: 'الحمد لله رب العالمين',
    sajda: false,
  );

  @override
  Future<List<Ayah>> surahAyahs(int surahId) async => const [_first, _second];

  @override
  Future<Ayah?> ayahBySurahAndNumber(int surahId, int numberInSurah) async =>
      null;

  @override
  Future<Surah?> surahById(int surahId) async => const Surah(
    id: 1,
    nameAr: 'الفاتحة',
    nameEn: 'Al-Fatihah',
    revelationType: 'makkah',
    ayahCount: 2,
    pagesStart: 1,
    pagesEnd: 1,
  );

  @override
  Future<Ayah?> ayahById(int ayahId) async => null;

  @override
  Future<List<Ayah>> ayahsForRange(
    int surahId,
    int fromAyah,
    int toAyah,
  ) async => const <Ayah>[];

  @override
  Future<void> toggleBookmark(int ayahId) async {}

  @override
  Future<void> deleteBookmark(int ayahId) async {}

  @override
  Stream<Set<int>> watchBookmarkedIds() => const Stream<Set<int>>.empty();

  @override
  Stream<List<BookmarkEntry>> watchBookmarkEntries() =>
      const Stream<List<BookmarkEntry>>.empty();
}

void main() {
  test('overlapping visible-ayah reports serialize; latest wins', () async {
    final lastRead = _ControlledLastRead();
    final cubit = ReaderCubit(
      ayahRepository: _Ayahs(),
      lastReadRepository: lastRead,
      surahId: 1,
      initialAyah: 1,
    );
    addTearDown(cubit.close);

    final started = cubit.start();
    await pumpEventQueue();
    lastRead.completeNext();
    await started;
    await pumpEventQueue();
    lastRead.issued.clear();

    final first = cubit.onVisibleAyah(2);
    final second = cubit.onVisibleAyah(3);
    final third = cubit.onVisibleAyah(4);

    // Only one write may be in flight; 3 is coalesced away by 4.
    expect(lastRead.issued, [2]);

    lastRead.completeNext();
    await pumpEventQueue();
    expect(lastRead.issued, [2, 4]);

    lastRead.completeNext();
    await Future.wait([first, second, third]);
    expect(lastRead.stored, 4);
  });
}

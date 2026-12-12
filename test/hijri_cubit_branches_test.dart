import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';

import 'package:quran_yahdi/features/hijri/data/hijri_offset_source.dart';
import 'package:quran_yahdi/features/hijri/data/hijri_service.dart';
import 'package:quran_yahdi/features/hijri/presentation/hijri_cubit.dart';
import 'package:quran_yahdi/features/hijri/presentation/hijri_state.dart';

class _OffsetSource implements HijriOffsetSource {
  _OffsetSource(this.saved);

  int saved;
  int saves = 0;
  bool failLoad = false;
  bool failSave = false;

  @override
  Future<int> loadOffsetDays() async {
    if (failLoad) throw StateError('read failed');
    return saved;
  }

  @override
  Future<void> saveOffsetDays(int days) async {
    saves++;
    if (failSave) throw StateError('write failed');
    saved = days;
  }
}

class _ThrowingTodayService extends HijriService {
  @override
  HijriCalendar fromGregorian(DateTime date) =>
      throw StateError('today conversion unavailable');
}

HijriCubit _cubit({
  HijriService? service,
  HijriOffsetSource? offset,
  String Function()? locale,
}) {
  final cubit = HijriCubit(
    service: service ?? HijriService(),
    offset: offset,
    locale: locale,
    clock: () => DateTime(2026, 12, 12),
  );
  addTearDown(cubit.close);
  return cubit;
}

HijriReady _ready(HijriCubit cubit) => cubit.state as HijriReady;

void main() {
  test('next advances one month inside the same year', () async {
    final cubit = _cubit();
    await cubit.show(1448, 5);

    await cubit.next();

    expect(_ready(cubit).month, 6);
    expect(_ready(cubit).year, 1448);
  });

  test('next rolls December into January of the next year', () async {
    final cubit = _cubit();
    await cubit.show(1448, 12);

    await cubit.next();

    expect(_ready(cubit).month, 1);
    expect(_ready(cubit).year, 1449);
  });

  test('prev steps back one month inside the same year', () async {
    final cubit = _cubit();
    await cubit.show(1448, 5);

    await cubit.prev();

    expect(_ready(cubit).month, 4);
    expect(_ready(cubit).year, 1448);
  });

  test('prev rolls January back into December of the prior year', () async {
    final cubit = _cubit();
    await cubit.show(1448, 1);

    await cubit.prev();

    expect(_ready(cubit).month, 12);
    expect(_ready(cubit).year, 1447);
  });

  test('next and prev before the first load are no-ops', () async {
    final cubit = _cubit();

    await cubit.next();
    await cubit.prev();

    expect(cubit.state, isA<HijriLoading>());
  });

  test('setOffset before start persists then shows today corrected', () async {
    final source = _OffsetSource(0);
    final cubit = _cubit(offset: source);

    await cubit.setOffset(1);

    expect(source.saved, 1);
    expect(_ready(cubit).dayOffset, 1);
  });

  test('setOffset clamps to the supported range on both ends', () async {
    final source = _OffsetSource(0);
    final cubit = _cubit(offset: source);
    await cubit.start();

    await cubit.setOffset(99);
    expect(source.saved, HijriService.maxOffsetDays);
    expect(_ready(cubit).dayOffset, HijriService.maxOffsetDays);

    await cubit.setOffset(-99);
    expect(source.saved, HijriService.minOffsetDays);
    expect(_ready(cubit).dayOffset, HijriService.minOffsetDays);
  });

  test('setOffset with the current value skips the write', () async {
    final source = _OffsetSource(1);
    final service = HijriService(offsetDays: 1);
    final cubit = _cubit(service: service, offset: source);
    await cubit.start();

    await cubit.setOffset(1);

    expect(source.saves, 0);
  });

  test('a failed offset write keeps the previous correction applied', () async {
    final source = _OffsetSource(0)..failSave = true;
    final cubit = _cubit(offset: source);
    await cubit.start();
    expect(_ready(cubit).dayOffset, 0);

    await cubit.setOffset(2);

    expect(source.saved, 0);
    expect(_ready(cubit).dayOffset, 0);
  });

  test('a failed offset read falls back to zero at start', () async {
    final source = _OffsetSource(2)..failLoad = true;
    final cubit = _cubit(offset: source);

    await cubit.start();

    expect(_ready(cubit).dayOffset, 0);
  });

  test('a today conversion failure emits the failed state', () async {
    final cubit = _cubit(service: _ThrowingTodayService());

    await cubit.jumpToToday();

    expect(cubit.state, isA<HijriFailed>());
  });

  test('the header uses the injected locale month name', () async {
    final cubit = _cubit(locale: () => 'en');
    await cubit.show(1448, 5);

    final ready = _ready(cubit);
    // Month 5 of 1448 is Jumada al-awwal; the pinned today (2026-12-12)
    // falls in Rajab of the same year, so the header names Rajab.
    expect(ready.monthName, contains('Jumada'));
    expect(ready.todayHeader, contains('Rajab'));
  });

  test('show marks exactly the pinned today cell inside its month', () async {
    final cubit = _cubit();
    final service = HijriService();
    final today = service.fromGregorian(DateTime(2026, 12, 12));

    await cubit.show(today.hYear, today.hMonth);

    final todays = _ready(cubit).cells.where((c) => c.isToday).toList();
    expect(todays, hasLength(1));
    expect(todays.single.hDay, today.hDay);
  });
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_yahdi/core/utils/app_log.dart';

import '../../../../core/utils/arabic_numbers.dart';
import '../data/hijri_offset_source.dart';
import '../data/hijri_service.dart';
import 'hijri_state.dart';

/// The Hijri calendar screen: one month grid plus today's header.
class HijriCubit extends Cubit<HijriState> {
  /// Creates the cubit; the constructor is side-effect free and does no
  /// work — [start] performs the first load.
  HijriCubit({
    required HijriService service,
    HijriOffsetSource? offset,
    String Function()? locale,
    DateTime Function()? clock,
  }) : _service = service,
       _offset = offset,
       _locale = locale,
       _clock = clock,
       super(const HijriState.loading());

  /// Loads the saved local correction, then shows today.
  Future<void> start() async {
    _service.offsetDays = await _loadOffsetDays();
    await jumpToToday();
  }

  final HijriService _service;
  final HijriOffsetSource? _offset;
  final String Function()? _locale;
  final DateTime Function()? _clock;

  String _language() => _locale?.call() ?? 'ar';

  DateTime _now() => _clock?.call() ?? DateTime.now();

  /// Shows the given Hijri month and emits the ready state.
  ///
  /// The grid is Saturday-first: [offset] is the number of empty cells
  /// before day 1 of the month.
  Future<void> show(int hijriYear, int hijriMonth) async {
    try {
      final length = _service.daysInMonth(hijriYear, hijriMonth);
      final firstGregorian = _service.toGregorian(hijriYear, hijriMonth, 1);
      // Saturday-first grid: Dart weekday Mon=1..Sun=7.
      final offset = (firstGregorian.weekday + 1) % 7;
      final todayHijri = _service.fromGregorian(_now());
      final cells = <HijriCell>[
        for (var day = 1; day <= length; day++)
          HijriCell(
            hDay: day,
            gDay: _service.toGregorian(hijriYear, hijriMonth, day).day,
            isToday:
                todayHijri.hYear == hijriYear &&
                todayHijri.hMonth == hijriMonth &&
                todayHijri.hDay == day,
          ),
      ];
      final language = _language();
      final todayHeader =
          '${_arabic(todayHijri.hDay)} ${_service.localizedMonthName(todayHijri.hYear, todayHijri.hMonth, locale: language)} ${_arabic(todayHijri.hYear)}';
      if (isClosed) return;
      emit(
        HijriState.ready(
          month: hijriMonth,
          year: hijriYear,
          monthName: _service.localizedMonthName(
            hijriYear,
            hijriMonth,
            locale: language,
          ),
          offset: offset,
          cells: cells,
          todayHeader: todayHeader,
          dayOffset: _service.offsetDays,
        ),
      );
    } on Object catch (error, stackTrace) {
      appLog(
        'hijri load failed',
        name: 'quran_yahdi/hijri',
        error: error,
        stackTrace: stackTrace,
      );
      if (isClosed) return;
      emit(const HijriState.failed());
    }
  }

  String _arabic(int n) => n.toArabicIndic;

  Future<int> _loadOffsetDays() async {
    try {
      return await _offset?.loadOffsetDays() ?? 0;
    } on Object catch (error, stackTrace) {
      appLog(
        'hijri offset read failed',
        name: 'quran_yahdi/hijri',
        error: error,
        stackTrace: stackTrace,
      );
      return 0;
    }
  }

  /// Sets the local correction, persists it, and re-renders the open month.
  Future<void> setOffset(int days) async {
    final safe = days < HijriService.minOffsetDays
        ? HijriService.minOffsetDays
        : (days > HijriService.maxOffsetDays
              ? HijriService.maxOffsetDays
              : days);
    if (safe == _service.offsetDays) return;
    // Persist before applying: a failed write must not show a correction that
    // silently disappears on the next launch.
    try {
      await _offset?.saveOffsetDays(safe);
    } on Object catch (error, stackTrace) {
      appLog(
        'hijri offset write failed',
        name: 'quran_yahdi/hijri',
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }
    _service.offsetDays = safe;
    final current = state;
    if (current is HijriReady) {
      await show(current.year, current.month);
    } else {
      await jumpToToday();
    }
  }

  /// Shows the next month (rolls the year over from month 12).
  Future<void> next() async {
    final state = this.state;
    if (state is! HijriReady) return;
    final month = state.month == 12 ? 1 : state.month + 1;
    final year = state.month == 12 ? state.year + 1 : state.year;
    await show(year, month);
  }

  /// Shows the previous month (rolls the year back from month 1).
  Future<void> prev() async {
    final state = this.state;
    if (state is! HijriReady) return;
    final month = state.month == 1 ? 12 : state.month - 1;
    final year = state.month == 1 ? state.year - 1 : state.year;
    await show(year, month);
  }

  /// Shows the month that contains today.
  Future<void> jumpToToday() async {
    try {
      final now = _now();
      final hijri = _service.fromGregorian(now);
      await show(hijri.hYear, hijri.hMonth);
    } on Object catch (error, stackTrace) {
      appLog(
        'hijri today failed',
        name: 'quran_yahdi/hijri',
        error: error,
        stackTrace: stackTrace,
      );
      if (isClosed) return;
      emit(const HijriState.failed());
    }
  }
}

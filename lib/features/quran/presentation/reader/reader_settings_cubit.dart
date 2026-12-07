import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_log.dart';
import '../../data/reader_layout_source.dart';
import '../../data/reader_settings_source.dart';
import 'reader_settings_state.dart';

/// Owns the reader's display settings: font scale and line height, their
/// clamps and their persistence.
///
/// Split out of `ReaderCubit` (2026-12-07 audit, F23): the reader cubit keeps
/// the surah load, bookmarks and last-read position; this one keeps a slider
/// drag from touching any of that. `load()` is called once by the route.
class ReaderSettingsCubit extends Cubit<ReaderSettingsState> {
  ReaderSettingsCubit({
    ReaderSettingsSource? settings,
    ReaderLayoutSource? layout,
  }) : _settings = settings,
       _layout = layout,
       super(const ReaderSettingsState());

  final ReaderSettingsSource? _settings;
  final ReaderLayoutSource? _layout;

  /// Reads the persisted values; failures keep the defaults and only log.
  Future<void> load() async {
    final (fontScale, lineHeight) = await (
      _loadFontScale(),
      _loadLineHeight(),
    ).wait;
    if (isClosed) return;
    emit(ReaderSettingsState(fontScale: fontScale, lineHeight: lineHeight));
  }

  Future<double> _loadFontScale() async {
    try {
      return await _settings?.loadFontScale() ?? 1.0;
    } on Object catch (error, stackTrace) {
      appLog(
        'reader font scale read failed',
        name: 'quran_yahdi/reader',
        error: error,
        stackTrace: stackTrace,
      );
      return 1.0;
    }
  }

  Future<double> _loadLineHeight() async {
    try {
      return await _layout?.loadLineHeight() ??
          ReaderLayoutSource.defaultLineHeight;
    } on Object catch (error, stackTrace) {
      appLog(
        'reader line height read failed',
        name: 'quran_yahdi/reader',
        error: error,
        stackTrace: stackTrace,
      );
      return ReaderLayoutSource.defaultLineHeight;
    }
  }

  static double _clampFontScale(double scale) =>
      scale < 0.8 ? 0.8 : (scale > 2.0 ? 2.0 : scale);

  static double _clampLineHeight(double lineHeight) =>
      lineHeight < ReaderLayoutSource.minLineHeight
      ? ReaderLayoutSource.minLineHeight
      : (lineHeight > ReaderLayoutSource.maxLineHeight
            ? ReaderLayoutSource.maxLineHeight
            : lineHeight);

  Future<void> _persistFontScale(double scale) async {
    try {
      await _settings?.saveFontScale(scale);
    } on Object catch (error, stackTrace) {
      appLog(
        'reader font scale write failed',
        name: 'quran_yahdi/reader',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _persistLineHeight(double lineHeight) async {
    try {
      await _layout?.saveLineHeight(lineHeight);
    } on Object catch (error, stackTrace) {
      appLog(
        'reader line height write failed',
        name: 'quran_yahdi/reader',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Preview during a slider drag: updates the visible state only. No write.
  Future<void> previewFontScale(double scale) async {
    if (isClosed) return;
    final safe = _clampFontScale(scale);
    if (safe == state.fontScale) return;
    emit(state.copyWith(fontScale: safe));
  }

  /// Commit once when the drag ends: persist the final visible value.
  Future<void> commitFontScale() => _persistFontScale(state.fontScale);

  /// Sets the font scale (0.8–2.0); a failed write keeps the on-screen value
  /// and only logs.
  Future<void> setFontScale(double scale) async {
    if (isClosed) return;
    final safe = _clampFontScale(scale);
    if (safe == state.fontScale) return;
    emit(state.copyWith(fontScale: safe));
    await _persistFontScale(safe);
  }

  /// Preview during a slider drag: updates the visible state only. No write.
  Future<void> previewLineHeight(double lineHeight) async {
    if (isClosed) return;
    final safe = _clampLineHeight(lineHeight);
    if (safe == state.lineHeight) return;
    emit(state.copyWith(lineHeight: safe));
  }

  /// Commit once when the drag ends: persist the final visible value.
  Future<void> commitLineHeight() => _persistLineHeight(state.lineHeight);

  /// Sets the line height (1.6–3.0); a failed write keeps the on-screen value
  /// and only logs.
  Future<void> setLineHeight(double lineHeight) async {
    if (isClosed) return;
    final safe = _clampLineHeight(lineHeight);
    if (safe == state.lineHeight) return;
    emit(state.copyWith(lineHeight: safe));
    await _persistLineHeight(safe);
  }
}

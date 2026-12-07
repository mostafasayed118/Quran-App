import 'package:freezed_annotation/freezed_annotation.dart';

part 'reader_settings_state.freezed.dart';

/// The reader's display settings, owned by `ReaderSettingsCubit`.
///
/// Kept out of [ReaderState]: a slider drag changes only these two values, and
/// the reader's ayah/bookmark state does not need to be rebuilt for it.
@freezed
abstract class ReaderSettingsState with _$ReaderSettingsState {
  const factory ReaderSettingsState({
    @Default(1.0) double fontScale,
    @Default(2.2) double lineHeight,
  }) = _ReaderSettingsState;
}

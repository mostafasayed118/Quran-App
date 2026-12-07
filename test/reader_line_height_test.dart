import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/features/quran/data/reader_layout_source.dart';
import 'package:quran_yahdi/features/quran/data/reader_settings_source.dart';
import 'package:quran_yahdi/features/quran/presentation/reader/reader_settings_cubit.dart';

class _Settings implements ReaderSettingsSource, ReaderLayoutSource {
  double scale = 1;
  double lineHeight = ReaderLayoutSource.defaultLineHeight;

  @override
  Future<double> loadFontScale() async => scale;

  @override
  Future<void> saveFontScale(double value) async {
    scale = value;
  }

  @override
  Future<double> loadLineHeight() async => lineHeight;

  @override
  Future<void> saveLineHeight(double value) async {
    lineHeight = value;
  }
}

void main() {
  test('the settings cubit loads and clamps the line height', () async {
    final settings = _Settings()..lineHeight = 2.5;
    final cubit = ReaderSettingsCubit(layout: settings);
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.lineHeight, 2.5);

    await cubit.setLineHeight(2.8);
    expect(cubit.state.lineHeight, 2.8);
    expect(settings.lineHeight, 2.8);

    await cubit.setLineHeight(0.5);
    expect(cubit.state.lineHeight, ReaderLayoutSource.minLineHeight);
    expect(settings.lineHeight, ReaderLayoutSource.minLineHeight);

    await cubit.setLineHeight(9);
    expect(cubit.state.lineHeight, ReaderLayoutSource.maxLineHeight);
    expect(settings.lineHeight, ReaderLayoutSource.maxLineHeight);
  });

  test('a malformed stored line height falls back to the default', () async {
    final cubit = ReaderSettingsCubit(layout: _ThrowingLayout());
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.lineHeight, ReaderLayoutSource.defaultLineHeight);
  });
}

class _ThrowingLayout implements ReaderLayoutSource {
  @override
  Future<double> loadLineHeight() async => throw StateError('corrupt row');

  @override
  Future<void> saveLineHeight(double lineHeight) async {}
}

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/features/quran/data/reader_settings_source.dart';
import 'package:quran_yahdi/features/quran/presentation/reader/reader_settings_cubit.dart';

class _Settings implements ReaderSettingsSource {
  double scale = 1;

  @override
  Future<double> loadFontScale() async => scale;

  @override
  Future<void> saveFontScale(double value) async {
    scale = value;
  }
}

void main() {
  test('the settings cubit clamps and persists the font scale', () async {
    final settings = _Settings();
    final cubit = ReaderSettingsCubit(settings: settings);
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.fontScale, 1);

    await cubit.setFontScale(1.5);
    expect(cubit.state.fontScale, 1.5);
    expect(settings.scale, 1.5);

    await cubit.setFontScale(0.2);
    expect(cubit.state.fontScale, 0.8);
    expect(settings.scale, 0.8);

    await cubit.setFontScale(3);
    expect(cubit.state.fontScale, 2);
    expect(settings.scale, 2);
  });
}

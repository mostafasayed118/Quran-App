// F22 (2026-12-07 audit): the route table reached into the recitation player
// cubit to start a surah. It now depends on a core/domain port.
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/app/di/injector.dart';
import 'package:quran_yahdi/core/domain/surah_playback.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_cubit.dart';

void main() {
  test('the playback cubit is registered as the surah playback port', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await configureDependencies();

    expect(getIt<SurahPlayback>(), isA<PlaybackCubit>());
  });
}

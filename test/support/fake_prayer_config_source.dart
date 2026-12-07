import 'dart:async';

import 'package:quran_yahdi/core/domain/prayer_config.dart';

/// Superset of the four per-file prayer-config doubles: a broadcast change
/// stream, failure switches and a save counter.
///
/// The copies had drifted (one had no stream, one counted saves, one could
/// throw); a shared shape keeps every test honest about the same contract.
class FakePrayerConfigSource implements PrayerConfigSource {
  FakePrayerConfigSource([this._current = PrayerConfig.egyptian]);

  PrayerConfig _current;
  final StreamController<PrayerConfig> _changes =
      StreamController<PrayerConfig>.broadcast();

  bool throwOnLoad = false;
  bool throwOnSave = false;
  int saves = 0;

  @override
  PrayerConfig get current => _current;

  @override
  Stream<PrayerConfig> get changes => _changes.stream;

  @override
  Future<PrayerConfig> load() async {
    if (throwOnLoad) throw StateError('load');
    return _current;
  }

  @override
  Future<void> save(PrayerConfig config) async {
    if (throwOnSave) throw StateError('save');
    saves++;
    _current = config;
    _changes.add(config);
  }
}

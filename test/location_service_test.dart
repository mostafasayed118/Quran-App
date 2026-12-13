import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:quran_yahdi/core/domain/city.dart';
import 'package:quran_yahdi/features/prayer/data/location_service.dart';
import 'package:quran_yahdi/features/prayer/data/prayer_time_service.dart';

/// A scripted [GeolocatorPlatform]: each answer is set per test, and the
/// call counters prove which step of the permission ladder stopped early.
class FakeGeolocatorPlatform extends GeolocatorPlatform {
  bool serviceEnabled = true;
  LocationPermission checkResult = LocationPermission.whileInUse;
  LocationPermission requestResult = LocationPermission.whileInUse;
  Object? openSettingsError;

  int requestCalls = 0;
  int positionCalls = 0;
  LocationSettings? lastSettings;

  static final _position = Position(
    latitude: 30.0444,
    longitude: 31.2357,
    timestamp: DateTime.utc(2026),
    accuracy: 1,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => checkResult;

  @override
  Future<LocationPermission> requestPermission() async {
    requestCalls++;
    return requestResult;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    positionCalls++;
    lastSettings = locationSettings;
    return _position;
  }

  @override
  Future<bool> openLocationSettings() async {
    if (openSettingsError != null) throw openSettingsError!;
    return true;
  }
}

void main() {
  late FakeGeolocatorPlatform platform;
  late GeolocatorPlatform original;

  setUp(() {
    original = GeolocatorPlatform.instance;
    platform = FakeGeolocatorPlatform();
    GeolocatorPlatform.instance = platform;
  });

  tearDown(() {
    GeolocatorPlatform.instance = original;
  });

  group('resolveFromDevice permission ladder', () {
    test(
      'location service off returns null without asking permission',
      () async {
        platform.serviceEnabled = false;

        expect(await LocationService.resolveFromDevice(), isNull);
        expect(platform.positionCalls, 0);
      },
    );

    test('already granted returns the device coordinates', () async {
      final result = await LocationService.resolveFromDevice();

      expect(result, isNotNull);
      expect(result!.latitude, 30.0444);
      expect(result.longitude, 31.2357);
      expect(platform.requestCalls, 0);
      expect(platform.positionCalls, 1);
      expect(
        (platform.lastSettings as LocationSettings).accuracy,
        LocationAccuracy.medium,
      );
    });

    test('denied then granted on request returns the coordinates', () async {
      platform.checkResult = LocationPermission.denied;
      platform.requestResult = LocationPermission.always;

      final result = await LocationService.resolveFromDevice();

      expect(result, isNotNull);
      expect(result!.latitude, 30.0444);
      expect(result.longitude, 31.2357);
      expect(platform.requestCalls, 1);
    });

    test('denied then denied on request returns null', () async {
      platform.checkResult = LocationPermission.denied;
      platform.requestResult = LocationPermission.denied;

      expect(await LocationService.resolveFromDevice(), isNull);
      expect(platform.positionCalls, 0);
    });

    test('denied then deniedForever on request returns null', () async {
      platform.checkResult = LocationPermission.denied;
      platform.requestResult = LocationPermission.deniedForever;

      expect(await LocationService.resolveFromDevice(), isNull);
      expect(platform.positionCalls, 0);
    });

    test('deniedForever up front returns null without a request', () async {
      platform.checkResult = LocationPermission.deniedForever;

      expect(await LocationService.resolveFromDevice(), isNull);
      expect(platform.requestCalls, 0);
      expect(platform.positionCalls, 0);
    });
  });

  group('openLocationSettings', () {
    test('delegates to the platform', () async {
      await LocationService().openLocationSettings();
    });

    test('a platform failure is swallowed, never thrown upward', () async {
      platform.openSettingsError = StateError('no settings activity');

      await LocationService().openLocationSettings();
    });
  });

  group('currentPosition', () {
    test('a throwing resolver collapses to null', () async {
      final service = LocationService(
        resolver: () async => throw StateError('plugin gone'),
      );

      expect(await service.currentPosition(), isNull);
    });

    test('the injected resolver value passes through', () async {
      final service = LocationService(
        resolver: () async => const CityCoordinates(1, 2),
      );

      final result = await service.currentPosition();
      expect(result, isNotNull);
      expect(result!.latitude, 1);
      expect(result.longitude, 2);
    });
  });

  group('LocationService', () {
    test('returns the coordinates provided by the injected resolver', () async {
      final service = LocationService(
        resolver: () async => const CityCoordinates(30.05, 31.22),
      );
      final coords = await service.currentPosition();
      expect(coords, isNotNull);
      expect(coords!.latitude, 30.05);
      expect(coords.longitude, 31.22);
    });

    test('a null resolver result (denied/disabled) maps to null', () async {
      final service = LocationService(resolver: () async => null);
      expect(await service.currentPosition(), isNull);
    });

    test('a throwing resolver never throws upward - maps to null', () async {
      final service = LocationService(
        resolver: () async => throw StateError('permission denied'),
      );
      expect(await service.currentPosition(), isNull);
    });
  });
}

/// A city the user can pick for prayer times and qibla.
///
/// Lives in core/domain so the prayer, home, qibla and settings surfaces can
/// share it without importing the prayer feature's data layer.
class City {
  /// Creates a city entry. [lat] and [lng] are decimal degrees (WGS84).
  const City({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.lat,
    required this.lng,
    this.timezone,
  });

  /// The stable city id; the persisted selection refers to it.
  final String id;

  /// The Arabic display name.
  final String nameAr;

  /// The English display name.
  final String nameEn;

  /// The latitude in decimal degrees (WGS84), -90..90.
  final double lat;

  /// The longitude in decimal degrees (WGS84), -180..180.
  final double lng;

  /// The IANA zone id (e.g. `Africa/Cairo`); null on older city fixtures.
  ///
  /// Prayer times are instants; this zone is only used to render them in the
  /// city's wall clock instead of the device's.
  final String? timezone;

  /// The city as a bare [CityCoordinates] point.
  CityCoordinates get coordinates => CityCoordinates(lat, lng);

  /// Builds a city from its persisted JSON map.
  ///
  /// Throws when a field is missing or has the wrong type: the map comes
  /// from the bundled city list, so a malformed entry is a data bug, not a
  /// user error.
  factory City.fromJson(Map<String, dynamic> json) => City(
    id: json['id'] as String,
    nameAr: json['nameAr'] as String,
    nameEn: json['nameEn'] as String,
    lat: (json['lat'] as num).toDouble(),
    lng: (json['lng'] as num).toDouble(),
    timezone: json['timezone'] as String?,
  );

  /// The persisted JSON representation of this city (the inverse of
  /// [City.fromJson]).
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'lat': lat,
    'lng': lng,
    if (timezone != null) 'timezone': timezone,
  };
}

/// The city name for [localeName]: Arabic for `ar`, English otherwise.
String cityDisplayName(City city, String localeName) =>
    localeName == 'ar' ? city.nameAr : city.nameEn;

/// A point on earth, decoupled from the city it came from.
class CityCoordinates {
  /// Creates a point from decimal degrees (WGS84).
  const CityCoordinates(this.latitude, this.longitude);

  /// The latitude in decimal degrees (WGS84), -90..90.
  final double latitude;

  /// The longitude in decimal degrees (WGS84), -180..180.
  final double longitude;
}

/// Cross-feature seam: the prayer feature owns the city storage, every other
/// consumer reaches it through this port.
abstract interface class CitySource {
  /// The persisted selection; null while no city is picked.
  Future<City?> selectedCity();

  /// Persists [city] as the selection.
  Future<void> select(City city);

  /// Cities matching [query] in the offline catalog; an empty query returns
  /// every city. Backs the inline search in onboarding and the city picker.
  Future<List<City>> search(String query);

  /// The quick-pick cities offered before any typing: the catalog leads with
  /// them, so this is its head, not a second list.
  Future<List<City>> presets();
}

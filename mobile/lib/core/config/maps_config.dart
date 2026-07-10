/// Google Maps API key for warehouse map picker and detail views.
///
/// Priority:
/// 1. `--dart-define=GOOGLE_MAPS_API_KEY=...` or `--dart-define-from-file=maps_secrets.json`
/// 2. [kDefaultGoogleMapsApiKey] below (local dev — change or use maps_secrets.json)
class MapsConfig {
  MapsConfig._();

  /// Local default so `flutter run` works without extra flags.
  /// Override via [maps_secrets.json] or dart-define for other environments.
  static const String kDefaultGoogleMapsApiKey =
      'AIzaSyCTWkuiXfzIp-O_AZqnC3b0UhytEgtB8kk';

  static const String googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
    defaultValue: kDefaultGoogleMapsApiKey,
  );

  static bool get isConfigured => googleMapsApiKey.isNotEmpty;

  /// Default map center (Casablanca) when no coordinates are saved.
  static const double defaultLatitude = 33.5731;
  static const double defaultLongitude = -7.5898;
}

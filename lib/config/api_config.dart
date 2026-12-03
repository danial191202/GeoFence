/// Address of the GeoMap backend. Override for another Wi-Fi network or an
/// Android emulator with --dart-define=API_BASE_URL=http://10.0.2.2:8082.
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.14.4.82:8082',
  );

  static const Duration timeout = Duration(seconds: 15);
}

/// Central place for the backend address.
///
/// Emulator  : set [useEmulator] = true  (Android emulator reaches your PC at 10.0.2.2).
/// Real phone: set [useEmulator] = false and put your PC's Wi-Fi IP in [deviceBaseUrl].
///
/// IMPORTANT: use HTTPS in production (and remove android:usesCleartextTraffic
/// from AndroidManifest.xml). Plain HTTP is only acceptable on a trusted dev network.
class ApiConfig {
  ApiConfig._();

  static const bool useEmulator = false; // true = Android emulator

  static const String emulatorBaseUrl = 'http://10.0.2.2:8082';
  static const String deviceBaseUrl = 'http://10.14.4.44:8082';

  static String get baseUrl => useEmulator ? emulatorBaseUrl : deviceBaseUrl;

  static const Duration timeout = Duration(seconds: 15);
}

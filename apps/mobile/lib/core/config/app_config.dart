/// Build-time configuration: flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8787
abstract final class AppConfig {
  /// 10.0.2.2 is the host machine from the Android emulator; use localhost on iOS simulator.
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8787');
}

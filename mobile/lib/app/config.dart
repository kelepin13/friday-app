import 'dart:io' show Platform;

/// Where the app finds its two backends.
///
/// Production (one server behind HTTPS):
///   flutter run --dart-define=SERVER_URL=https://friday.example.duckdns.org
///   → Job Hunt API at SERVER_URL/api, Friday at SERVER_URL/friday
///
/// Development: the Job Hunt API on port 3000 and Friday on port 8080 of your computer.
/// Override each with --dart-define=API_URL=... and --dart-define=FRIDAY_URL=...
class AppConfig {
  static const _server = String.fromEnvironment('SERVER_URL');
  static const _api = String.fromEnvironment('API_URL');
  static const _friday = String.fromEnvironment('FRIDAY_URL');

  /// The Android emulator reaches the host machine through 10.0.2.2.
  static String get _host => Platform.isAndroid ? 'http://10.0.2.2' : 'http://localhost';

  static String get apiUrl {
    if (_api.isNotEmpty) return _api;
    if (_server.isNotEmpty) return '${_trim(_server)}/api';
    return '$_host:3000/api';
  }

  static String get fridayUrl {
    if (_friday.isNotEmpty) return _friday;
    if (_server.isNotEmpty) return '${_trim(_server)}/friday';
    return '$_host:8080/friday';
  }

  static String _trim(String url) => url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}

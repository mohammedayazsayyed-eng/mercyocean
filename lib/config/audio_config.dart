import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Audio host address.
/// - Starts with the default below (built into the app).
/// - Each launch, it quietly checks naqshbandiindia.com for a newer address
///   and remembers it, so the host can be changed without an app update.
class AudioConfig {
  AudioConfig._();

  // Used if the config file can't be reached.
  static const String _defaultBaseUrl =
      'https://pub-51e5db1746bd40cabed10bc6f62928e5.r2.dev';

  // Small JSON file on the website.
  static const String _configUrl =
      'https://naqshbandiindia.com/mercyoceans-config.json';

  static const String _prefKey = 'audio_base_url';

  static String baseUrl = _defaultBaseUrl;

  /// Call once at startup. Returns quickly; the refresh runs in the background.
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    if (_isValid(saved)) baseUrl = saved!;
    _refresh(prefs); // not awaited on purpose
  }

  static Future<void> _refresh(SharedPreferences prefs) async {
    try {
      final res = await Dio().get(
        _configUrl,
        options: Options(
          receiveTimeout: const Duration(seconds: 5),
          sendTimeout: const Duration(seconds: 5),
          responseType: ResponseType.plain, // read as text, parse ourselves
        ),
      );
      final raw = res.data;
      final data = raw is String ? json.decode(raw) : raw;
      if (data is Map) {
        final url = data['audio_base_url'];
        if (url is String && _isValid(url)) {
          final clean =
              url.endsWith('/') ? url.substring(0, url.length - 1) : url;
          baseUrl = clean;
          await prefs.setString(_prefKey, clean);
        }
      }
    } catch (_) {
      // Ignore: keep the saved or default address.
    }
  }

  static bool _isValid(String? url) =>
      url != null && url.startsWith('https://') && url.length > 12;
}
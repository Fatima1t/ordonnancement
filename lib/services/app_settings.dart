import 'package:shared_preferences/shared_preferences.dart';

import '../api_config.dart';

/// URL serveur et délai HTTP (persistés localement).
class AppSettings {
  AppSettings._({this.customBaseUrl, required this.timeoutSeconds});

  static const String _keyUrl = 'api_base_url_v1';
  static const String _keyTimeout = 'api_timeout_sec_v1';

  static AppSettings? _instance;

  static AppSettings get instance {
    assert(_instance != null, 'Appeler AppSettings.init() avant runApp');
    return _instance!;
  }

  final String? customBaseUrl;
  final int timeoutSeconds;

  String get baseUrl {
    final custom = customBaseUrl?.trim();
    if (custom != null && custom.isNotEmpty) {
      var u = custom;
      if (!u.startsWith('http://') && !u.startsWith('https://')) {
        u = 'http://$u';
      }
      return u.endsWith('/') ? u.substring(0, u.length - 1) : u;
    }
    return ApiConfig.defaultBaseUrl;
  }

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _instance = AppSettings._(
      customBaseUrl: prefs.getString(_keyUrl),
      timeoutSeconds: (prefs.getInt(_keyTimeout) ?? 45).clamp(10, 300),
    );
  }

  static Future<void> save({String? customBaseUrl, int? timeoutSeconds}) async {
    final prefs = await SharedPreferences.getInstance();
    if (customBaseUrl != null) {
      final t = customBaseUrl.trim();
      if (t.isEmpty) {
        await prefs.remove(_keyUrl);
      } else {
        await prefs.setString(_keyUrl, t);
      }
    }
    if (timeoutSeconds != null) {
      await prefs.setInt(_keyTimeout, timeoutSeconds.clamp(10, 300));
    }
    await init();
  }
}

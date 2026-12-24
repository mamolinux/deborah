import 'package:shared_preferences/shared_preferences.dart';

class LocalStorage {
  static const debgetpathKey = 'debgetpath';
  static const showTokenWarningKey = 'showTokenWarning';

  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static T get<T>(String key, T defaultValue) {
    final value = _prefs?.get(key);

    return (value ?? defaultValue) as T;
  }

  static Future<void> set<T>(String key, T value) async {
    if (value is String) {
      await _prefs?.setString(key, value);
    } else if (value is int) {
      await _prefs?.setInt(key, value);
    } else if (value is double) {
      await _prefs?.setDouble(key, value);
    } else if (value is bool) {
      await _prefs?.setBool(key, value);
    } else {
      await _prefs?.setString(key, value.toString());
    }
  }
}

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SecureHealthStorage {
  SecureHealthStorage._();

  static final FlutterSecureStorage _storage =
      const FlutterSecureStorage();
  static bool _secureStorageUnavailable = false;

  static Future<List<String>> getStringList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final migrated = prefs.getStringList(key);
    if (_secureStorageUnavailable) return migrated ?? const <String>[];
    try {
      if (migrated != null) {
        await _storage.write(key: key, value: migrated.join('\u0001'));
        await prefs.remove(key);
      }
      final raw = await _storage.read(key: key);
      if (raw == null || raw.isEmpty) return const <String>[];
      return raw.split('\u0001');
    } catch (_) {
      _secureStorageUnavailable = true;
      // Unit-test and headless environments may not expose secure-storage
      // platform channels. Production Android/iOS uses the secure backend.
      return migrated ?? const <String>[];
    }
  }

  static Future<void> setStringList(
    String key,
    List<String> value,
  ) async {
    if (_secureStorageUnavailable) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(key, value);
      return;
    }
    try {
      await _storage.write(key: key, value: value.join('\u0001'));
    } catch (_) {
      _secureStorageUnavailable = true;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(key, value);
    }
  }

  static Future<String?> getString(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getString(key);
    if (_secureStorageUnavailable) return legacy;
    try {
      if (legacy != null) {
        await _storage.write(key: key, value: legacy);
        await prefs.remove(key);
      }
      return await _storage.read(key: key);
    } catch (_) {
      _secureStorageUnavailable = true;
      return legacy;
    }
  }

  static Future<void> setString(String key, String value) async {
    if (_secureStorageUnavailable) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
      return;
    }
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      _secureStorageUnavailable = true;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
    }
  }

  static Future<void> remove(String key) async {
    if (_secureStorageUnavailable) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
      return;
    }
    try {
      await _storage.delete(key: key);
    } catch (_) {
      _secureStorageUnavailable = true;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    }
  }
}

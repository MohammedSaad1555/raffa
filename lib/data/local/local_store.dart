import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Encrypted on-device store (AES-256, key kept in Keychain/Keystore).
class LocalStore {
  final Box<String> _box;
  LocalStore._(this._box);

  static const _keyName = 'raffa_hive_key_v1';

  static Future<LocalStore> open() async {
    const secure = FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true));
    var keyStr = await secure.read(key: _keyName);
    if (keyStr == null) {
      keyStr = base64UrlEncode(Hive.generateSecureKey());
      await secure.write(key: _keyName, value: keyStr);
    }
    final box = await Hive.openBox<String>('raffa_v1', encryptionCipher: HiveAesCipher(base64Url.decode(keyStr)));
    return LocalStore._(box);
  }

  Map<String, dynamic>? getMap(String key) {
    final v = _box.get(key);
    return v == null ? null : Map<String, dynamic>.from(jsonDecode(v) as Map);
  }

  Future<void> putMap(String key, Map<String, dynamic> value) => _box.put(key, jsonEncode(value));

  List<Map<String, dynamic>> getList(String key) {
    final v = _box.get(key);
    if (v == null) return [];
    return [for (final e in jsonDecode(v) as List) Map<String, dynamic>.from(e as Map)];
  }

  Future<void> putList(String key, List<Map<String, dynamic>> value) => _box.put(key, jsonEncode(value));

  Future<void> remove(String key) => _box.delete(key);

  /// Wipes user data but keeps device-level settings (e.g. onboarding seen).
  Future<void> clearUserData() async {
    final keep = _box.get(Keys.settings);
    await _box.clear();
    if (keep != null) await _box.put(Keys.settings, keep);
  }
}

class Keys {
  static const profile = 'profile';
  static const plan = 'plan';
  static const states = 'states';
  static const sessions = 'sessions';
  static const meals = 'meals';
  static const water = 'water';
  static const bodyWeight = 'body_weight';
  static const settings = 'settings';
  static const localUser = 'local_user';
  static const coachReview = 'coach_review';
  static const unlocked = 'unlocked_achievements';
}

import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// The PIN is kept as a salted hash, outside the exported data.
class AppLock {
  static const _key = 'hala_pin';
  static const _storage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true));
  static bool enabled = false;

  static Future<void> load() async {
    enabled = await _storage.containsKey(key: _key);
  }

  static Future<String> _hash(String pin, List<int> salt) async {
    final key =
        await Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 20000, bits: 256)
            .deriveKey(secretKey: SecretKey(utf8.encode(pin)), nonce: salt);
    return base64Encode(await key.extractBytes());
  }

  static Future<void> set(String pin) async {
    final r = Random.secure();
    final salt = List<int>.generate(16, (_) => r.nextInt(256));
    await _storage.write(
        key: _key, value: '${base64Encode(salt)}:${await _hash(pin, salt)}');
    enabled = true;
  }

  static Future<bool> check(String pin) async {
    final saved = await _storage.read(key: _key);
    if (saved == null) return true;
    final parts = saved.split(':');
    return await _hash(pin, base64Decode(parts[0])) == parts[1];
  }

  static Future<void> clear() async {
    await _storage.delete(key: _key);
    enabled = false;
  }

  static Future<bool> biometric(String reason) async {
    try {
      return await LocalAuthentication().authenticate(
          localizedReason: reason,
          options: const AuthenticationOptions(biometricOnly: true));
    } catch (_) {
      return false;
    }
  }
}

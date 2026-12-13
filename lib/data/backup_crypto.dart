import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// The backup is encrypted on the phone with a passphrase that never leaves it,
/// so whoever runs the server cannot read health data.
class BackupCrypto {
  static const iterations = 210000;

  static Future<SecretKey> _key(String pass, List<int> salt, int rounds) =>
      Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: rounds, bits: 256)
          .deriveKey(secretKey: SecretKey(utf8.encode(pass)), nonce: salt);

  static Future<String> encrypt(String plain, String pass,
          {int rounds = iterations}) =>
      Isolate.run(() async {
        final random = Random.secure();
        final salt = List<int>.generate(16, (_) => random.nextInt(256));
        final box = await AesGcm.with256bits().encrypt(utf8.encode(plain),
            secretKey: await _key(pass, salt, rounds));
        return jsonEncode({
          'v': 1,
          'rounds': rounds,
          'salt': base64Encode(salt),
          'box': base64Encode(box.concatenation()),
        });
      });

  /// Throws if the passphrase is wrong or the data was modified.
  static Future<String> decrypt(String payload, String pass) =>
      Isolate.run(() async {
        final j = jsonDecode(payload) as Map<String, dynamic>;
        final box = SecretBox.fromConcatenation(base64Decode(j['box'] as String),
            nonceLength: 12, macLength: 16);
        final key = await _key(
            pass, base64Decode(j['salt'] as String), j['rounds'] as int);
        return utf8.decode(await AesGcm.with256bits().decrypt(box, secretKey: key));
      });
}

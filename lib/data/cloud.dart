import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'backup_crypto.dart';

// The publishable key is meant to ship inside the app; row level security is
// what protects the data.
const _url = String.fromEnvironment('SUPABASE_URL',
    defaultValue: 'https://nfwkucodztiatjncyyil.supabase.co');
const _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_Jlzrs_yGiVw5zuBd1awyKg_U5Fa0A46');

/// Password reset by emailed code needs custom SMTP and an edited template.
const resetEnabled = bool.fromEnvironment('RESET_ENABLED');

/// Keeps the login session in encrypted storage.
class _SecureSession extends LocalStorage {
  const _SecureSession();
  static const _s = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true));
  static const _k = 'hala_session';

  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() => _s.containsKey(key: _k);
  @override
  Future<String?> accessToken() => _s.read(key: _k);
  @override
  Future<void> persistSession(String persistSessionString) =>
      _s.write(key: _k, value: persistSessionString);
  @override
  Future<void> removePersistedSession() => _s.delete(key: _k);
}

/// Optional account. The app works fully without it.
class Cloud {
  static bool available = false;

  static Future<void> init() async {
    if (_url.isEmpty || _anonKey.isEmpty) return;
    try {
      await Supabase.initialize(
        url: _url,
        anonKey: _anonKey,
        authOptions:
            const FlutterAuthClientOptions(localStorage: _SecureSession()),
      );
      available = true;
    } catch (_) {
      available = false;
    }
  }

  static SupabaseClient get _db => Supabase.instance.client;
  static String? get email => _db.auth.currentUser?.email;

  /// Returns false when the email must be confirmed before signing in.
  static Future<bool> signUp(String email, String password) async {
    final res = await _db.auth.signUp(email: email, password: password);
    return res.session != null;
  }

  static Future<void> signIn(String email, String password) =>
      _db.auth.signInWithPassword(email: email, password: password);

  static Future<void> signOut() => _db.auth.signOut();

  static Future<void> sendResetCode(String email) =>
      _db.auth.resetPasswordForEmail(email);

  static Future<void> resetPassword(
      String email, String code, String password) async {
    await _db.auth
        .verifyOTP(email: email, token: code, type: OtpType.recovery);
    await _db.auth.updateUser(UserAttributes(password: password));
  }

  static Future<void> backup(String data, String passphrase) async {
    final payload = await BackupCrypto.encrypt(data, passphrase);
    await _db.from('backups').upsert({
      'user_id': _db.auth.currentUser!.id,
      'payload': payload,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  /// null when there is no backup yet.
  static Future<String?> restore(String passphrase) async {
    final row = await _db.from('backups').select('payload').maybeSingle();
    if (row == null) return null;
    return BackupCrypto.decrypt(row['payload'] as String, passphrase);
  }

  static bool get signedIn => available && email != null;

  static Future<List<Map<String, dynamic>>> publishedContent() => _db
      .from('content')
      .select('id,kind,category,title_ar,title_en,body_ar,body_en')
      .eq('published', true)
      .order('created_at', ascending: false)
      .limit(200);

  static Future<void> sendFeedback(String kind, String message) =>
      _db.from('feedback').insert({'kind': kind, 'message': message});

  /// Throws [FunctionException] on limit or configuration errors.
  static Future<String> ask(
      List<Map<String, String>> messages, String? record) async {
    final res = await _db.functions.invoke('assistant',
        body: {'messages': messages, if (record != null) 'record': record});
    return (res.data as Map)['text'] as String;
  }

  static Future<void> deleteAccount() async {
    await _db.rpc('delete_my_account');
    await _db.auth.signOut(scope: SignOutScope.local);
  }
}

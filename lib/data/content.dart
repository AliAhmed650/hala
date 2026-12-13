import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'cloud.dart';

/// Public content published from the admin panel, cached for offline use.
class Content {
  static const _key = 'hala_content_v1';
  static const _storage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true));
  static List<Map<String, dynamic>> _items = [];

  static List<Map<String, dynamic>> ofKind(String kind) =>
      _items.where((i) => i['kind'] == kind).toList();

  static void _parse(String raw) => _items = [
        for (final i in jsonDecode(raw) as List) i as Map<String, dynamic>
      ];

  static Future<void> load() async {
    try {
      final cached = await _storage.read(key: _key);
      if (cached != null) _parse(cached);
    } catch (_) {}
  }

  static Future<bool> refresh() async {
    if (!Cloud.available) return false;
    try {
      final raw = jsonEncode(await Cloud.publishedContent());
      _parse(raw);
      await _storage.write(key: _key, value: raw);
      return true;
    } catch (_) {
      return false; // offline: keep the cache
    }
  }
}

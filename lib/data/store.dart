import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../logic/cycle_engine.dart';
import 'models.dart';

abstract class Vault {
  Future<String?> read();
  Future<void> write(String data);
  Future<void> clear();
}

/// Encrypted on-device storage (Android Keystore / iOS Keychain).
class SecureVault implements Vault {
  static const _key = 'hala_data_v1';
  final _s = const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true));

  @override
  Future<String?> read() => _s.read(key: _key);
  @override
  Future<void> write(String data) => _s.write(key: _key, value: data);
  @override
  Future<void> clear() => _s.delete(key: _key);
}

class Store extends ChangeNotifier {
  Store(this.vault);
  final Vault vault;

  Profile profile = Profile();
  List<Period> periods = [];
  Map<String, DayLog> logs = {};
  List<Medication> medications = [];
  List<Appointment> appointments = [];
  Future<void> _pending = Future.value();

  CycleEngine get engine => CycleEngine(periods, profile);

  Future<void> load() async {
    final raw = await vault.read();
    if (raw != null) _apply(raw);
  }

  /// Replaces local data with a restored backup.
  Future<void> restoreFrom(String raw) async {
    _apply(raw);
    return save();
  }

  /// Parses everything first, so bad input changes nothing.
  void _apply(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final newProfile = Profile.fromJson(j['profile'] as Map<String, dynamic>);
    final newPeriods = [
      for (final p in j['periods'] as List)
        Period.fromJson(p as Map<String, dynamic>)
    ];
    final newLogs = {
      for (final e in (j['logs'] as Map<String, dynamic>).entries)
        e.key: DayLog.fromJson(e.value as Map<String, dynamic>)
    };
    final newMeds = [
      for (final m in (j['medications'] ?? const []) as List)
        Medication.fromJson(m as Map<String, dynamic>)
    ];
    final newAppointments = [
      for (final a in (j['appointments'] ?? const []) as List)
        Appointment.fromJson(a as Map<String, dynamic>)
    ];
    medications = newMeds;
    appointments = newAppointments;
    profile = newProfile;
    periods = newPeriods;
    logs = newLogs;
    notifyListeners();
  }

  String export() => jsonEncode({
        'version': 1,
        'profile': profile.toJson(),
        'periods': [for (final p in periods) p.toJson()],
        'logs': {for (final e in logs.entries) e.key: e.value.toJson()},
        'medications': [for (final m in medications) m.toJson()],
        'appointments': [for (final a in appointments) a.toJson()],
      });

  /// Writes are chained so an older snapshot can never overwrite a newer one.
  Future<void> save() {
    notifyListeners();
    final snapshot = export();
    return _pending =
        _pending.catchError((_) {}).then((_) => vault.write(snapshot));
  }

  DayLog logFor(DateTime d) => logs[dayKey(d)]?.copy() ?? DayLog();

  Future<void> setLog(DateTime d, DayLog log) {
    if (log.isEmpty) {
      logs.remove(dayKey(d));
    } else {
      logs[dayKey(d)] = log;
    }
    return save();
  }

  bool overlaps(Period candidate) {
    final e = engine;
    final cEnd = e.endOf(candidate);
    return periods.any((p) =>
        p.id != candidate.id &&
        !candidate.start.isAfter(e.endOf(p)) &&
        !p.start.isAfter(cEnd));
  }

  Future<void> upsertPeriod(Period p) {
    periods = [...periods.where((x) => x.id != p.id), p]
      ..sort((a, b) => a.start.compareTo(b.start));
    return save();
  }

  Future<void> deletePeriod(String id) {
    periods = periods.where((x) => x.id != id).toList();
    return save();
  }

  Future<void> upsertMedication(Medication m) {
    medications = [...medications.where((x) => x.id != m.id), m];
    return save();
  }

  Future<void> deleteMedication(String id) {
    medications = medications.where((x) => x.id != id).toList();
    return save();
  }

  Future<void> upsertAppointment(Appointment a) {
    appointments = [...appointments.where((x) => x.id != a.id), a]
      ..sort((x, y) => x.at.compareTo(y.at));
    return save();
  }

  Future<void> deleteAppointment(String id) {
    appointments = appointments.where((x) => x.id != id).toList();
    return save();
  }

  Future<void> wipe() async {
    await _pending.catchError((_) {});
    await vault.clear();
    profile = Profile();
    periods = [];
    logs = {};
    medications = [];
    appointments = [];
    notifyListeners();
  }
}

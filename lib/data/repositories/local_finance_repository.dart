import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'finance_repository.dart';

/// Local-first JSON repository backed by [SharedPreferences].
class LocalFinanceRepository implements FinanceRepository {
  LocalFinanceRepository(this._prefs);

  final SharedPreferences _prefs;

  String _keyFor(String userId) {
    final safeId = userId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return 'moneva_snapshot_v1_$safeId';
  }

  @override
  Future<FinanceSnapshot> load(String userId) async {
    final raw = _prefs.getString(_keyFor(userId));
    if (raw == null || raw.isEmpty) {
      return FinanceSnapshot.initial(userId);
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return FinanceSnapshot.fromJson(decoded);
    } catch (_) {
      return FinanceSnapshot.initial(userId);
    }
  }

  @override
  Future<void> save(FinanceSnapshot snapshot) async {
    final encoded = jsonEncode(snapshot.toJson());
    await _prefs.setString(_keyFor(snapshot.profile.id), encoded);
  }

  @override
  Future<void> clear(String userId) async {
    await _prefs.remove(_keyFor(userId));
  }
}

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'offline_credential_record.dart';

class OfflineAuthStore {
  static const String _storageKey = 'gavac_offline_credentials_v1';

  Future<Map<String, OfflineCredentialRecord>> _readAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    final out = <String, OfflineCredentialRecord>{};
    if (raw == null || raw.isEmpty) return out;
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    for (final entry in decoded.entries) {
      if (entry.value is Map<String, dynamic>) {
        out[entry.key.trim().toLowerCase()] = OfflineCredentialRecord.fromJson(entry.value as Map<String, dynamic>);
      }
    }
    return out;
  }

  Future<void> _writeAll(Map<String, OfflineCredentialRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = <String, dynamic>{};
    for (final entry in records.entries) {
      encoded[entry.key.trim().toLowerCase()] = entry.value.toJson();
    }
    await prefs.setString(_storageKey, jsonEncode(encoded));
  }

  Future<void> saveCredential(OfflineCredentialRecord record) async {
    final k = record.email.trim().toLowerCase();
    final records = await _readAll();
    records[k] = record;
    await _writeAll(records);
  }

  Future<OfflineCredentialRecord?> getCredential(String email) async {
    final records = await _readAll();
    return records[email.trim().toLowerCase()];
  }

  Future<void> removeCredential(String email) async {
    final records = await _readAll();
    records.remove(email.trim().toLowerCase());
    await _writeAll(records);
  }
}

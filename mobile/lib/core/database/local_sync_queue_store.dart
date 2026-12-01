import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../sync/models/sync_queue_item.dart';

class LocalSyncQueueStore {
  const LocalSyncQueueStore();
  static const String _queueKey = 'gavac_offline_sync_queue_v1';

  Future<List<SyncQueueItem>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_queueKey);
    final items = <SyncQueueItem>[];
    if (raw == null || raw.isEmpty) return items;
    final decoded = jsonDecode(raw) as List<dynamic>;
    for (final entry in decoded) {
      if (entry is Map<String, dynamic>) items.add(SyncQueueItem.fromJson(entry));
    }
    return items;
  }

  Future<void> _saveAll(List<SyncQueueItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final list = <Map<String, dynamic>>[];
    for (final item in items) { list.add(item.toJson()); }
    await prefs.setString(_queueKey, jsonEncode(list));
  }

  Future<void> enqueue(SyncQueueItem item) async {
    final items = await getAll();
    items.add(item);
    await _saveAll(items);
  }

  Future<void> updateItem(SyncQueueItem updated) async {
    final items = await getAll();
    final idx = items.indexWhere((item) => item.localId == updated.localId);
    if (idx != -1) { items[idx] = updated; await _saveAll(items); }
  }

  Future<void> removeSynced() async {
    final items = await getAll();
    items.removeWhere((item) => item.status == SyncItemStatus.synced);
    await _saveAll(items);
  }
}

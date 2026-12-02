import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/local_sync_queue_store.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/sync/models/sync_queue_item.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/sync/validators/sync_payload_validator.dart';

class InventoryCreateResult {
  const InventoryCreateResult({
    required this.item,
    required this.queuedOffline,
  });

  final InventoryItem item;
  final bool queuedOffline;
}

class InventoryDeleteResult {
  const InventoryDeleteResult({
    required this.queuedOffline,
  });

  final bool queuedOffline;
}

class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.quantity,
    required this.minimumQuantity,
    this.isPendingSync = false,
  });

  factory InventoryItem.fromJson(Map<String, dynamic> json) => InventoryItem(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        category: json['category'] as String? ?? 'GENERAL',
        unit: json['unit'] as String? ?? 'unidades',
        quantity: (json['quantity'] as num?)?.toDouble() ?? 0.0,
        minimumQuantity: (json['minimum_quantity'] as num?)?.toDouble() ?? 0.0,
        isPendingSync: json['is_pending_sync'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'unit': unit,
        'quantity': quantity,
        'minimum_quantity': minimumQuantity,
        'is_pending_sync': isPendingSync,
      };

  final int id;
  final String name;
  final String category;
  final String unit;
  final double quantity;
  final double minimumQuantity;
  final bool isPendingSync;

  bool get isLowStock => quantity <= minimumQuantity;
}

abstract interface class InventoryRepository {
  Future<List<InventoryItem>> listItems();
  Future<InventoryCreateResult> createItem(String name, double quantity);
  Future<InventoryDeleteResult> deactivateItem(int id);
  Future<int> pendingQueueCount();
  Future<SyncBatchSummary> syncPending();
}

class InventoryApiService implements InventoryRepository {
  const InventoryApiService({
    this._queueStore = const LocalSyncQueueStore(),
    this._syncEngine,
  });

  final LocalSyncQueueStore _queueStore;
  final SyncEngine? _syncEngine;

  SyncEngine get _engine => _syncEngine ?? SyncEngine(store: _queueStore);

  String get _cacheKey {
    final farmPart = AppSession.farmId?.toString() ?? 'default';
    return 'gavac_inventory_items_farm_$farmPart';
  }

  String? get _optionalToken {
    final token = AppSession.accessToken;
    if (token == null || token.isEmpty) return null;
    return token;
  }

  String get _requiredToken {
    final token = _optionalToken;
    if (token == null) {
      throw const ApiException(
        401,
        'Inicia sesion para consultar el inventario.',
      );
    }
    return token;
  }

  Future<void> _saveItemsCache(List<InventoryItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance().timeout(const Duration(milliseconds: 250));
      final encoded = items.map((item) => item.toJson()).toList();
      await prefs.setString(_cacheKey, jsonEncode(encoded));
    } catch (_) {}
  }

  Future<List<InventoryItem>> _readItemsCache() async {
    try {
      final prefs = await SharedPreferences.getInstance().timeout(const Duration(milliseconds: 250));
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      final out = <InventoryItem>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          out.add(InventoryItem.fromJson(entry));
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<int> pendingQueueCount() async {
    try {
      final all = await _queueStore
          .getAll()
          .timeout(const Duration(milliseconds: 250));
      var count = 0;
      for (final item in all) {
        if (item.module == 'insumos' && item.status != SyncItemStatus.synced) {
          count++;
        }
      }
      return count;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<SyncBatchSummary> syncPending() => _engine.syncPending();

  @override
  Future<List<InventoryItem>> listItems() async {
    final token = _optionalToken;
    if (token == null) {
      final cached = await _readItemsCache();
      if (cached.isNotEmpty) return cached;
      throw const ApiException(
        401,
        'Inicia sesion para consultar el inventario.',
      );
    }
    try {
      final response = await ApiClient.get('/api/v1/inventory', token: token);
      if (response is! List) {
        throw const FormatException('La respuesta del inventario no es valida.');
      }
      final items = response
          .map((item) => InventoryItem.fromJson(item as Map<String, dynamic>))
          .toList();
      await _saveItemsCache(items);
      return items;
    } on ApiException catch (error) {
      if (error.statusCode == 0 || AppSession.isOfflineSession) {
        final cached = await _readItemsCache();
        if (cached.isNotEmpty) return cached;
      }
      rethrow;
    }
  }

  @override
  Future<InventoryCreateResult> createItem(String name, double quantity) async {
    final cleanName = name.trim();
    final payload = <String, dynamic>{
      'name': cleanName,
      'category': 'GENERAL',
      'unit': 'unidades',
      'quantity': quantity,
    };

    final token = _optionalToken;
    if (token != null && !AppSession.isOfflineSession) {
      try {
        final response = await ApiClient.post(
          '/api/v1/inventory',
          payload,
          token: token,
        );
        final created = InventoryItem.fromJson(response);
        final current = await _readItemsCache();
        await _saveItemsCache([created, ...current]);
        return InventoryCreateResult(item: created, queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final localId = -DateTime.now().microsecondsSinceEpoch;
    final queueItem = SyncQueueItem(
      localId: 'inventory_$localId',
      module: 'insumos',
      endpoint: '/api/v1/inventory',
      method: 'POST',
      payload: payload,
      createdAtIso: DateTime.now().toUtc().toIso8601String(),
    );

    final validation = SyncPayloadValidator.validate(queueItem);
    if (!validation.isValid) {
      throw ApiException(
        422,
        validation.errorMessage ?? 'Datos invalidos para guardar sin conexion.',
      );
    }

    await _queueStore.enqueue(queueItem);

    final localItem = InventoryItem(
      id: localId,
      name: cleanName,
      category: 'GENERAL',
      unit: 'unidades',
      quantity: quantity,
      minimumQuantity: 0.0,
      isPendingSync: true,
    );

    final current = await _readItemsCache();
    await _saveItemsCache([localItem, ...current]);
    return InventoryCreateResult(item: localItem, queuedOffline: true);
  }

  @override
  Future<InventoryDeleteResult> deactivateItem(int id) async {
    final current = await _readItemsCache();
    final updated = current.where((item) => item.id != id).toList();

    if (id < 0) {
      await _saveItemsCache(updated);
      return const InventoryDeleteResult(queuedOffline: true);
    }

    final token = _requiredToken;
    if (!AppSession.isOfflineSession) {
      try {
        await ApiClient.delete('/api/v1/inventory/$id', token: token);
        await _saveItemsCache(updated);
        return const InventoryDeleteResult(queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final queueItem = SyncQueueItem(
      localId: 'inventory_del_${id}_$stamp',
      module: 'insumos',
      endpoint: '/api/v1/inventory/$id',
      method: 'DELETE',
      payload: const {},
      createdAtIso: DateTime.now().toUtc().toIso8601String(),
    );
    await _queueStore.enqueue(queueItem);
    await _saveItemsCache(updated);
    return const InventoryDeleteResult(queuedOffline: true);
  }
}

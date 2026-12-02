import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/local_sync_queue_store.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/sync/models/sync_queue_item.dart';
import '../../../animales/data/models/animal_option.dart';

export '../../../animales/data/models/animal_option.dart';

class ProductionCreateResult {
  const ProductionCreateResult({
    required this.records,
    required this.queuedOffline,
  });

  final List<ProductionRecord> records;
  final bool queuedOffline;
}

class ProductionDeleteResult {
  const ProductionDeleteResult({required this.queuedOffline});

  final bool queuedOffline;
}

class ProductionRecord {
  const ProductionRecord({
    required this.id,
    required this.animalId,
    required this.animalTag,
    required this.recordType,
    required this.quantity,
    required this.unit,
    required this.recordedAt,
  });

  factory ProductionRecord.fromJson(Map<String, dynamic> json) =>
      ProductionRecord(
        id: json['id'] as int,
        animalId: json['animal_id'] as int,
        animalTag: json['animal_tag'] as String,
        recordType: json['record_type'] as String,
        quantity: (json['quantity'] as num).toDouble(),
        unit: json['unit'] as String,
        recordedAt: DateTime.parse(json['recorded_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'animal_id': animalId,
        'animal_tag': animalTag,
        'record_type': recordType,
        'quantity': quantity,
        'unit': unit,
        'recorded_at': recordedAt.toIso8601String(),
      };

  final int id;
  final int animalId;
  final String animalTag;
  final String recordType;
  final double quantity;
  final String unit;
  final DateTime recordedAt;

  bool get isMilk => recordType == 'MILK';
}

abstract interface class ProductionRepository {
  Future<List<AnimalOption>> listAnimals();
  Future<List<ProductionRecord>> listRecords();
  Future<ProductionCreateResult> createRecords({
    required int animalId,
    double? milkLiters,
    double? weightKg,
  });
  Future<ProductionDeleteResult> deleteRecord(int id);
}

class ProductionApiService implements ProductionRepository {
  ProductionApiService({LocalSyncQueueStore? queueStore})
      : _queueStore = queueStore ?? const LocalSyncQueueStore();

  static const _recordsCacheKey = 'gavac_cache_production_records_v1';
  static const _animalsCacheKey = 'gavac_cache_production_animals_v1';

  final LocalSyncQueueStore _queueStore;

  String? get _optionalToken {
    final token = AppSession.accessToken;
    if (token == null || token.isEmpty) return null;
    return token;
  }

  String get _requiredToken {
    final token = _optionalToken;
    if (token == null && !AppSession.isOfflineSession) {
      throw const ApiException(
        401,
        'Inicia sesión para consultar la producción.',
      );
    }
    return token ?? '';
  }

  @override
  Future<List<AnimalOption>> listAnimals() async {
    final token = _requiredToken;
    if (AppSession.isOfflineSession) {
      return _readAnimalsCache();
    }
    try {
      final response = await ApiClient.get('/api/v1/animals', token: token);
      if (response is! List) {
        throw const FormatException('La respuesta de animales no es válida.');
      }
      final animals = response
          .map((animal) => AnimalOption.fromJson(animal as Map<String, dynamic>))
          .toList();
      await _saveAnimalsCache(animals);
      return animals;
    } on ApiException catch (error) {
      if (error.statusCode == 0 || AppSession.isOfflineSession) {
        final cached = await _readAnimalsCache();
        if (cached.isNotEmpty) return cached;
      }
      rethrow;
    }
  }

  @override
  Future<List<ProductionRecord>> listRecords() async {
    final token = _requiredToken;
    if (AppSession.isOfflineSession) {
      return _readRecordsCache();
    }
    try {
      final records = _parseRecords(
        await ApiClient.get('/api/v1/production', token: token),
      );
      await _saveRecordsCache(records);
      return records;
    } on ApiException catch (error) {
      if (error.statusCode == 0 || AppSession.isOfflineSession) {
        final cached = await _readRecordsCache();
        if (cached.isNotEmpty) return cached;
      }
      rethrow;
    }
  }

  @override
  Future<ProductionCreateResult> createRecords({
    required int animalId,
    double? milkLiters,
    double? weightKg,
  }) async {
    _requiredToken;
    final payload = <String, dynamic>{
      'animal_id': animalId,
      if (milkLiters != null) 'milk_liters': milkLiters,
      if (weightKg != null) 'weight_kg': weightKg,
    };

    final token = _optionalToken;
    if (token != null && !AppSession.isOfflineSession) {
      try {
        final response = await ApiClient.post(
          '/api/v1/production',
          payload,
          token: token,
        );
        final created = _parseRecords(response);
        final current = await _readRecordsCache();
        await _saveRecordsCache([...created, ...current]);
        return ProductionCreateResult(records: created, queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final localId = -stamp;
    final animals = await _readAnimalsCache();
    final matched = animals.cast<AnimalOption?>().firstWhere(
          (a) => a?.id == animalId,
          orElse: () => null,
        );
    final tag = matched?.tag ?? 'Animal #$animalId';
    final now = DateTime.now();

    final localRecords = <ProductionRecord>[];
    if (milkLiters != null) {
      localRecords.add(
        ProductionRecord(
          id: localId,
          animalId: animalId,
          animalTag: tag,
          recordType: 'MILK',
          quantity: milkLiters,
          unit: 'L',
          recordedAt: now,
        ),
      );
    }
    if (weightKg != null) {
      localRecords.add(
        ProductionRecord(
          id: localId - 1,
          animalId: animalId,
          animalTag: tag,
          recordType: 'WEIGHT',
          quantity: weightKg,
          unit: 'kg',
          recordedAt: now,
        ),
      );
    }

    await _queueStore.enqueue(
      SyncQueueItem(
        localId: 'prod_create_$stamp',
        module: 'produccion',
        endpoint: '/api/v1/production',
        method: 'POST',
        payload: payload,
        createdAtIso: now.toUtc().toIso8601String(),
      ),
    );

    final current = await _readRecordsCache();
    await _saveRecordsCache([...localRecords, ...current]);
    return ProductionCreateResult(records: localRecords, queuedOffline: true);
  }

  @override
  Future<ProductionDeleteResult> deleteRecord(int id) async {
    final updated = (await _readRecordsCache())
        .where((item) => item.id != id)
        .toList();

    if (id < 0) {
      await _saveRecordsCache(updated);
      return const ProductionDeleteResult(queuedOffline: true);
    }

    final token = _requiredToken;
    if (!AppSession.isOfflineSession) {
      try {
        await ApiClient.delete('/api/v1/production/$id', token: token);
        await _saveRecordsCache(updated);
        return const ProductionDeleteResult(queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    await _queueStore.enqueue(
      SyncQueueItem(
        localId: 'prod_del_${id}_$stamp',
        module: 'produccion',
        endpoint: '/api/v1/production/$id',
        method: 'DELETE',
        payload: const {},
        createdAtIso: DateTime.now().toUtc().toIso8601String(),
      ),
    );
    await _saveRecordsCache(updated);
    return const ProductionDeleteResult(queuedOffline: true);
  }

  List<ProductionRecord> _parseRecords(dynamic response) {
    if (response is! List) {
      throw const FormatException(
        'La respuesta de los registros de producción no es válida.',
      );
    }
    return response
        .map(
          (record) => ProductionRecord.fromJson(record as Map<String, dynamic>),
        )
        .toList();
  }

  Future<List<ProductionRecord>> _readRecordsCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_recordsCacheKey);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .map((item) => ProductionRecord.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveRecordsCache(List<ProductionRecord> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _recordsCacheKey,
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }

  Future<List<AnimalOption>> _readAnimalsCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_animalsCacheKey);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .map((item) => AnimalOption.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveAnimalsCache(List<AnimalOption> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _animalsCacheKey,
      jsonEncode(
        items.map((item) => {'id': item.id, 'tag': item.tag}).toList(),
      ),
    );
  }
}

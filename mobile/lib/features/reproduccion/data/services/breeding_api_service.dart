import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/local_sync_queue_store.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/sync/models/sync_queue_item.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/sync/validators/sync_payload_validator.dart';
import '../../../../core/utils/date_format.dart';
import '../../../animales/data/models/animal_option.dart';

export '../../../animales/data/models/animal_option.dart';

const Map<String, dynamic> breedingEventLabels = {
  'CELO': 'Celo',
  'INSEMINACION': 'Inseminación',
  'PRENEZ': 'Preñez',
  'PARTO': 'Parto',
};

class BreedingCreateResult {
  const BreedingCreateResult({
    required this.record,
    required this.queuedOffline,
  });

  final BreedingRecord record;
  final bool queuedOffline;
}

class BreedingDeleteResult {
  const BreedingDeleteResult({
    required this.queuedOffline,
  });

  final bool queuedOffline;
}

class BreedingRecord {
  const BreedingRecord({
    required this.id,
    required this.animalId,
    required this.animalTag,
    required this.recordType,
    required this.recordedAt,
    required this.status,
    this.animalName,
    this.expectedAt,
    this.notes,
    this.isPendingSync = false,
  });

  factory BreedingRecord.fromJson(Map<String, dynamic> json) => BreedingRecord(
        id: json['id'] as int,
        animalId: json['animal_id'] as int,
        animalTag: json['animal_tag'] as String? ?? 'SIN CHAPETA',
        animalName: json['animal_name'] as String?,
        recordType: json['record_type'] as String? ?? 'CELO',
        recordedAt: parseApiDate(json['recorded_at']) ?? DateTime.now(),
        expectedAt: parseApiDate(json['expected_at']),
        notes: json['notes'] as String?,
        status: json['status'] as String? ?? 'REGISTRADO',
        isPendingSync: json['is_pending_sync'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'animal_id': animalId,
        'animal_tag': animalTag,
        'animal_name': animalName,
        'record_type': recordType,
        'recorded_at': isoDate(recordedAt),
        'expected_at': expectedAt != null ? isoDate(expectedAt!) : null,
        'notes': notes,
        'status': status,
        'is_pending_sync': isPendingSync,
      };

  final int id;
  final int animalId;
  final String animalTag;
  final String? animalName;
  final String recordType;
  final DateTime recordedAt;
  final DateTime? expectedAt;
  final String? notes;
  final String status;
  final bool isPendingSync;

  String get label => breedingEventLabels[recordType] ?? recordType;
}

abstract interface class BreedingRepository {
  Future<List<AnimalOption>> listAnimals();
  Future<List<BreedingRecord>> listRecords();
  Future<BreedingCreateResult> createRecord({
    required int animalId,
    required String animalTag,
    String? animalName,
    required String recordType,
    required DateTime recordedAt,
    String? notes,
  });
  Future<BreedingDeleteResult> deleteRecord(int id);
  Future<int> pendingQueueCount();
  Future<SyncBatchSummary> syncPending();
}

class BreedingApiService implements BreedingRepository {
  const BreedingApiService({
    this._queueStore = const LocalSyncQueueStore(),
    this._syncEngine,
  });

  final LocalSyncQueueStore _queueStore;
  final SyncEngine? _syncEngine;

  SyncEngine get _engine => _syncEngine ?? SyncEngine(store: _queueStore);

  String get _scopeSuffix {
    final farmPart = AppSession.farmId?.toString() ?? 'default';
    return 'farm_$farmPart';
  }

  String get _animalsCacheKey => 'gavac_breeding_animals_$_scopeSuffix';
  String get _recordsCacheKey => 'gavac_breeding_records_$_scopeSuffix';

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
        'Inicia sesión para consultar la reproducción.',
      );
    }
    return token;
  }

  Future<void> _saveAnimalsCache(List<AnimalOption> animals) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = animals
          .map(
            (a) => {
              'id': a.id,
              'tag': a.tag,
              'name': a.name,
              'sex': a.isFemale ? 'F' : 'M',
            },
          )
          .toList();
      await prefs.setString(_animalsCacheKey, jsonEncode(encoded));
    } catch (_) {}
  }

  Future<List<AnimalOption>> _readAnimalsCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_animalsCacheKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      final out = <AnimalOption>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          out.add(AnimalOption.fromJson(entry));
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveRecordsCache(List<BreedingRecord> records) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = records.map((r) => r.toJson()).toList();
      await prefs.setString(_recordsCacheKey, jsonEncode(encoded));
    } catch (_) {}
  }

  Future<List<BreedingRecord>> _readRecordsCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_recordsCacheKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      final out = <BreedingRecord>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          out.add(BreedingRecord.fromJson(entry));
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<int> pendingQueueCount() async {
    final all = await _queueStore.getAll();
    var count = 0;
    for (final item in all) {
      if (item.module == 'reproduccion' && item.status != SyncItemStatus.synced) {
        count++;
      }
    }
    return count;
  }

  @override
  Future<SyncBatchSummary> syncPending() => _engine.syncPending();

  @override
  Future<List<AnimalOption>> listAnimals() async {
    final token = _optionalToken;
    if (token == null) {
      final cached = await _readAnimalsCache();
      if (cached.isNotEmpty) return cached;
      throw const ApiException(
        401,
        'Inicia sesión para consultar la reproducción.',
      );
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
  Future<List<BreedingRecord>> listRecords() async {
    final token = _optionalToken;
    if (token == null) {
      final cached = await _readRecordsCache();
      if (cached.isNotEmpty) return cached;
      throw const ApiException(
        401,
        'Inicia sesión para consultar la reproducción.',
      );
    }
    try {
      final response = await ApiClient.get(
        '/api/v1/breeding-records',
        token: token,
      );
      if (response is! List) {
        throw const FormatException(
          'La respuesta de los eventos reproductivos no es válida.',
        );
      }
      final records = response
          .map((item) => BreedingRecord.fromJson(item as Map<String, dynamic>))
          .toList();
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
  Future<BreedingCreateResult> createRecord({
    required int animalId,
    required String animalTag,
    String? animalName,
    required String recordType,
    required DateTime recordedAt,
    String? notes,
  }) async {
    final normalizedNotes =
        (notes != null && notes.trim().isNotEmpty) ? notes.trim() : null;
    final payload = <String, dynamic>{
      'animal_id': animalId,
      'record_type': recordType,
      'recorded_at': isoDate(recordedAt),
      if (normalizedNotes != null) 'notes': normalizedNotes,
    };

    final token = _optionalToken;
    if (token != null && !AppSession.isOfflineSession) {
      try {
        final response = await ApiClient.post(
          '/api/v1/breeding-records',
          payload,
          token: token,
        );
        final created = BreedingRecord.fromJson(response);
        final current = await _readRecordsCache();
        await _saveRecordsCache([created, ...current]);
        return BreedingCreateResult(record: created, queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final localId = -DateTime.now().microsecondsSinceEpoch;
    final queueItem = SyncQueueItem(
      localId: 'breed_$localId',
      module: 'reproduccion',
      endpoint: '/api/v1/breeding-records',
      method: 'POST',
      payload: payload,
      createdAtIso: DateTime.now().toUtc().toIso8601String(),
    );

    final validation = SyncPayloadValidator.validate(queueItem);
    if (!validation.isValid) {
      throw ApiException(
        422,
        validation.errorMessage ?? 'Datos inválidos para guardar sin conexión.',
      );
    }

    await _queueStore.enqueue(queueItem);

    final expectedAt = recordType == 'PRENEZ'
        ? recordedAt.add(const Duration(days: 283))
        : null;

    final localRecord = BreedingRecord(
      id: localId,
      animalId: animalId,
      animalTag: animalTag,
      animalName: animalName,
      recordType: recordType,
      recordedAt: recordedAt,
      expectedAt: expectedAt,
      notes: normalizedNotes,
      status: 'PENDIENTE_SYNC',
      isPendingSync: true,
    );

    final current = await _readRecordsCache();
    await _saveRecordsCache([localRecord, ...current]);
    return BreedingCreateResult(record: localRecord, queuedOffline: true);
  }

  @override
  Future<BreedingDeleteResult> deleteRecord(int id) async {
    final current = await _readRecordsCache();
    final updated = current.where((r) => r.id != id).toList();

    if (id < 0) {
      await _saveRecordsCache(updated);
      return const BreedingDeleteResult(queuedOffline: true);
    }

    final token = _requiredToken;
    if (!AppSession.isOfflineSession) {
      try {
        await ApiClient.delete('/api/v1/breeding-records/$id', token: token);
        await _saveRecordsCache(updated);
        return const BreedingDeleteResult(queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final queueItem = SyncQueueItem(
      localId: 'breed_del_${id}_$stamp',
      module: 'reproduccion',
      endpoint: '/api/v1/breeding-records/$id',
      method: 'DELETE',
      payload: const {},
      createdAtIso: DateTime.now().toUtc().toIso8601String(),
    );
    await _queueStore.enqueue(queueItem);
    await _saveRecordsCache(updated);
    return const BreedingDeleteResult(queuedOffline: true);
  }
}



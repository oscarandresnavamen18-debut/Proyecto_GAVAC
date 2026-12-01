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

class HealthCreateResult {
  const HealthCreateResult({
    required this.record,
    required this.queuedOffline,
  });

  final HealthRecord record;
  final bool queuedOffline;
}

class HealthDeleteResult {
  const HealthDeleteResult({
    required this.queuedOffline,
  });

  final bool queuedOffline;
}

class HealthRecord {
  const HealthRecord({
    required this.id,
    required this.animalId,
    required this.animalTag,
    required this.recordType,
    required this.diagnosis,
    required this.recordedAt,
    required this.status,
    this.animalName,
    this.treatment,
    this.dose,
    this.veterinarian,
    this.nextCheckAt,
    this.notes,
    this.isPendingSync = false,
  });

  factory HealthRecord.fromJson(Map<String, dynamic> json) => HealthRecord(
        id: json['id'] as int,
        animalId: json['animal_id'] as int,
        animalTag: json['animal_tag'] as String? ?? 'SIN CHAPETA',
        animalName: json['animal_name'] as String?,
        recordType: json['record_type'] as String? ?? 'VACUNA',
        diagnosis: json['diagnosis'] as String? ?? '',
        treatment: json['treatment'] as String?,
        dose: json['dose'] as String?,
        veterinarian: json['veterinarian'] as String?,
        recordedAt: parseApiDate(json['recorded_at']) ?? DateTime.now(),
        nextCheckAt: parseApiDate(json['next_check_at']),
        notes: json['notes'] as String?,
        status: json['status'] as String? ?? 'VIGENTE',
        isPendingSync: json['is_pending_sync'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'animal_id': animalId,
        'animal_tag': animalTag,
        'animal_name': animalName,
        'record_type': recordType,
        'diagnosis': diagnosis,
        'treatment': treatment,
        'dose': dose,
        'veterinarian': veterinarian,
        'recorded_at': isoDate(recordedAt),
        'next_check_at': nextCheckAt != null ? isoDate(nextCheckAt!) : null,
        'notes': notes,
        'status': status,
        'is_pending_sync': isPendingSync,
      };

  final int id;
  final int animalId;
  final String animalTag;
  final String? animalName;
  // VACUNA o TRATAMIENTO.
  final String recordType;
  final String diagnosis;
  final String? treatment;
  final String? dose;
  final String? veterinarian;
  final DateTime recordedAt;
  final DateTime? nextCheckAt;
  final String? notes;
  // VIGENTE, PROXIMO_A_VENCER, VENCIDO, EN_TRATAMIENTO o FINALIZADO.
  final String status;
  final bool isPendingSync;

  bool get isVaccine => recordType == 'VACUNA';
}

abstract interface class HealthRepository {
  Future<List<AnimalOption>> listAnimals();
  Future<List<HealthRecord>> listRecords();
  Future<HealthCreateResult> createRecord({
    required int animalId,
    required String animalTag,
    String? animalName,
    required String recordType,
    required String diagnosis,
    required DateTime recordedAt,
    String? treatment,
    String? dose,
    String? veterinarian,
    DateTime? nextCheckAt,
    String? notes,
  });
  Future<HealthDeleteResult> deleteRecord(int id);
  Future<int> pendingQueueCount();
  Future<SyncBatchSummary> syncPending();
}

class HealthApiService implements HealthRepository {
  const HealthApiService({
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

  String get _animalsCacheKey => 'gavac_health_animals_$_scopeSuffix';
  String get _recordsCacheKey => 'gavac_health_records_$_scopeSuffix';

  String? get _optionalToken {
    final token = AppSession.accessToken;
    if (token == null || token.isEmpty) return null;
    return token;
  }

  String get _requiredToken {
    final token = _optionalToken;
    if (token == null) {
      throw const ApiException(401, 'Inicia sesion para consultar la sanidad.');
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
              'tag_id': a.tag,
              'name': a.name,
              'gender': a.isFemale ? 'HEMBRA' : 'MACHO',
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

  Future<void> _saveRecordsCache(List<HealthRecord> records) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = records.map((r) => r.toJson()).toList();
      await prefs.setString(_recordsCacheKey, jsonEncode(encoded));
    } catch (_) {}
  }

  Future<List<HealthRecord>> _readRecordsCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_recordsCacheKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      final out = <HealthRecord>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          out.add(HealthRecord.fromJson(entry));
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
      if (item.module == 'sanidad' && item.status != SyncItemStatus.synced) {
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
      throw const ApiException(401, 'Inicia sesion para consultar la sanidad.');
    }
    try {
      final response = await ApiClient.get('/api/v1/animals', token: token);
      if (response is! List) {
        throw const FormatException('La respuesta de animales no es valida.');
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
  Future<List<HealthRecord>> listRecords() async {
    final token = _optionalToken;
    if (token == null) {
      final cached = await _readRecordsCache();
      if (cached.isNotEmpty) return cached;
      throw const ApiException(
        401,
        'Inicia sesion para consultar los registros sanitarios.',
      );
    }
    try {
      final response = await ApiClient.get(
        '/api/v1/health-records',
        token: token,
      );
      if (response is! List) {
        throw const FormatException(
          'La respuesta de los registros sanitarios no es valida.',
        );
      }
      final records = response
          .map((item) => HealthRecord.fromJson(item as Map<String, dynamic>))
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
  Future<HealthCreateResult> createRecord({
    required int animalId,
    required String animalTag,
    String? animalName,
    required String recordType,
    required String diagnosis,
    required DateTime recordedAt,
    String? treatment,
    String? dose,
    String? veterinarian,
    DateTime? nextCheckAt,
    String? notes,
  }) async {
    final cleanDiagnosis = diagnosis.trim();
    final cleanTreatment =
        (treatment != null && treatment.trim().isNotEmpty) ? treatment.trim() : null;
    final cleanDose =
        (dose != null && dose.trim().isNotEmpty) ? dose.trim() : null;
    final cleanVet =
        (veterinarian != null && veterinarian.trim().isNotEmpty)
            ? veterinarian.trim()
            : null;
    final cleanNotes =
        (notes != null && notes.trim().isNotEmpty) ? notes.trim() : null;

    final payload = <String, dynamic>{
      'animal_id': animalId,
      'record_type': recordType,
      'diagnosis': cleanDiagnosis,
      'recorded_at': isoDate(recordedAt),
      if (cleanTreatment != null) 'treatment': cleanTreatment,
      if (cleanDose != null) 'dose': cleanDose,
      if (cleanVet != null) 'veterinarian': cleanVet,
      if (nextCheckAt != null) 'next_check_at': isoDate(nextCheckAt),
      if (cleanNotes != null) 'notes': cleanNotes,
    };

    final token = _optionalToken;
    if (token != null && !AppSession.isOfflineSession) {
      try {
        final response = await ApiClient.post(
          '/api/v1/health-records',
          payload,
          token: token,
        );
        final created = HealthRecord.fromJson(response);
        final current = await _readRecordsCache();
        await _saveRecordsCache([created, ...current]);
        return HealthCreateResult(record: created, queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final localId = -DateTime.now().microsecondsSinceEpoch;
    final queueItem = SyncQueueItem(
      localId: 'health_$localId',
      module: 'sanidad',
      endpoint: '/api/v1/health-records',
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

    final localRecord = HealthRecord(
      id: localId,
      animalId: animalId,
      animalTag: animalTag,
      animalName: animalName,
      recordType: recordType,
      diagnosis: cleanDiagnosis,
      treatment: cleanTreatment,
      dose: cleanDose,
      veterinarian: cleanVet,
      recordedAt: recordedAt,
      nextCheckAt: nextCheckAt,
      notes: cleanNotes,
      status: recordType == 'VACUNA' ? 'VIGENTE' : 'EN_TRATAMIENTO',
      isPendingSync: true,
    );

    final current = await _readRecordsCache();
    await _saveRecordsCache([localRecord, ...current]);
    return HealthCreateResult(record: localRecord, queuedOffline: true);
  }

  @override
  Future<HealthDeleteResult> deleteRecord(int id) async {
    final current = await _readRecordsCache();
    final updated = current.where((r) => r.id != id).toList();

    if (id < 0) {
      await _saveRecordsCache(updated);
      return const HealthDeleteResult(queuedOffline: true);
    }

    final token = _requiredToken;
    if (!AppSession.isOfflineSession) {
      try {
        await ApiClient.delete('/api/v1/health-records/$id', token: token);
        await _saveRecordsCache(updated);
        return const HealthDeleteResult(queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final queueItem = SyncQueueItem(
      localId: 'health_del_${id}_$stamp',
      module: 'sanidad',
      endpoint: '/api/v1/health-records/$id',
      method: 'DELETE',
      payload: const {},
      createdAtIso: DateTime.now().toUtc().toIso8601String(),
    );
    await _queueStore.enqueue(queueItem);
    await _saveRecordsCache(updated);
    return const HealthDeleteResult(queuedOffline: true);
  }
}

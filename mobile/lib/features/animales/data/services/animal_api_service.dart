import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/local_sync_queue_store.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/sync/models/sync_queue_item.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/sync/validators/sync_payload_validator.dart';

class AnimalCreateResult {
  const AnimalCreateResult({
    required this.animal,
    required this.queuedOffline,
  });

  final AnimalRecord animal;
  final bool queuedOffline;
}

class AnimalUpdateResult {
  const AnimalUpdateResult({
    required this.animal,
    required this.queuedOffline,
  });

  final AnimalRecord animal;
  final bool queuedOffline;
}

class AnimalDeleteResult {
  const AnimalDeleteResult({
    required this.queuedOffline,
  });

  final bool queuedOffline;
}

class AnimalRecord {
  const AnimalRecord({
    required this.id,
    required this.chapeta,
    required this.raza,
    required this.sexo,
    required this.fechaNacimiento,
    required this.pesoKg,
    this.estado = 'ACTIVO',
    this.loteId,
    this.isPendingSync = false,
  });

  factory AnimalRecord.fromJson(Map<String, dynamic> json) => AnimalRecord(
        id: json['id'] as int,
        chapeta: json['tag_id'] as String? ?? '',
        raza: json['breed'] as String? ?? 'Holstein',
        sexo: (json['gender'] as String? ?? 'HEMBRA') == 'MACHO'
            ? 'Macho'
            : 'Hembra',
        fechaNacimiento:
            DateTime.tryParse(json['birth_date'] as String? ?? '') ??
                DateTime.now(),
        pesoKg: (json['current_weight'] as num?)?.toDouble() ?? 0.0,
        estado: json['status'] as String? ?? 'ACTIVO',
        loteId: json['lote_id'] as int?,
        isPendingSync: json['is_pending_sync'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'tag_id': chapeta,
        'breed': raza,
        'gender': sexo == 'Macho' ? 'MACHO' : 'HEMBRA',
        'birth_date': fechaNacimiento.toIso8601String().split('T').first,
        'current_weight': pesoKg,
        'status': estado,
        'lote_id': loteId,
        'is_pending_sync': isPendingSync,
      };

  final int id;
  final String chapeta;
  final String raza;
  final String sexo;
  final DateTime fechaNacimiento;
  final double pesoKg;
  // ACTIVO (en la finca), VENDIDO o MUERTO.
  final String estado;
  // Potrero donde esta el animal (null = sin potrero).
  final int? loteId;
  final bool isPendingSync;

  bool get enFinca => estado == 'ACTIVO';

  /// Texto del estado para mostrar: Activo, Vendido o Muerto.
  String get estadoTexto =>
      estado.isEmpty ? '' : estado[0] + estado.substring(1).toLowerCase();

  String get especie => 'Bovino';
  String get peso => pesoKg == pesoKg.roundToDouble()
      ? '${pesoKg.toStringAsFixed(0)} kg'
      : '${pesoKg.toStringAsFixed(1)} kg';

  String get edad {
    final today = DateTime.now();
    var months =
        (today.year - fechaNacimiento.year) * 12 +
        today.month -
        fechaNacimiento.month;
    if (today.day < fechaNacimiento.day) months--;
    if (months < 12) return '$months meses';
    final years = months ~/ 12;
    final remainingMonths = months % 12;
    return remainingMonths == 0
        ? '$years ${years == 1 ? 'año' : 'años'}'
        : '$years ${years == 1 ? 'año' : 'años'} y $remainingMonths meses';
  }
}

/// Lee un peso escrito por el usuario: acepta "230", "230,5", "230kg" o
/// "230 KG". Devuelve null si no es un numero mayor que cero.
double? parsePesoKg(String? value) {
  final cleaned = (value ?? '')
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'\s*(kgs?|kilos?|kilogramos?)$'), '')
      .replaceAll(',', '.')
      .trim();
  final peso = double.tryParse(cleaned);
  return peso != null && peso > 0 ? peso : null;
}

abstract interface class AnimalRepository {
  /// Todos los animales de la finca, incluidos los vendidos y muertos.
  Future<List<AnimalRecord>> listAnimals();

  Future<AnimalCreateResult> createAnimal({
    required String chapeta,
    required String raza,
    required String sexo,
    required DateTime fechaNacimiento,
    required double pesoKg,
    int? loteId,
  });

  Future<AnimalUpdateResult> updateAnimal(
    int id, {
    required String chapeta,
    required String raza,
    required String sexo,
    required DateTime fechaNacimiento,
    required double pesoKg,
  });

  Future<AnimalDeleteResult> deleteAnimal(int id);
  Future<int> pendingQueueCount();
  Future<SyncBatchSummary> syncPending();
}

class AnimalApiService implements AnimalRepository {
  const AnimalApiService({
    this._queueStore = const LocalSyncQueueStore(),
    this._syncEngine,
  });

  final LocalSyncQueueStore _queueStore;
  final SyncEngine? _syncEngine;

  SyncEngine get _engine => _syncEngine ?? SyncEngine(store: _queueStore);

  String get _cacheKey {
    final farmPart = AppSession.farmId?.toString() ?? 'default';
    return 'gavac_animals_farm_$farmPart';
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
        'Inicia sesion para consultar los animales.',
      );
    }
    return token;
  }

  Future<void> _saveAnimalsCache(List<AnimalRecord> animals) async {
    try {
      final prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(milliseconds: 250));
      final encoded = animals.map((a) => a.toJson()).toList();
      await prefs.setString(_cacheKey, jsonEncode(encoded));
    } catch (_) {}
  }

  Future<List<AnimalRecord>> _readAnimalsCache() async {
    try {
      final prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(milliseconds: 250));
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      final out = <AnimalRecord>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          out.add(AnimalRecord.fromJson(entry));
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
        if (item.module == 'animales' && item.status != SyncItemStatus.synced) {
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
  Future<List<AnimalRecord>> listAnimals() async {
    final token = _optionalToken;
    if (token == null) {
      final cached = await _readAnimalsCache();
      if (cached.isNotEmpty) return cached;
      throw const ApiException(
        401,
        'Inicia sesion para consultar los animales.',
      );
    }
    try {
      final response = await ApiClient.get(
        '/api/v1/animals?estado=todos',
        token: token,
      );
      if (response is! List) {
        throw const FormatException('La respuesta de animales no es valida.');
      }
      final animals = response
          .map(
            (animal) => AnimalRecord.fromJson(animal as Map<String, dynamic>),
          )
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
  Future<AnimalCreateResult> createAnimal({
    required String chapeta,
    required String raza,
    required String sexo,
    required DateTime fechaNacimiento,
    required double pesoKg,
    int? loteId,
  }) async {
    final cleanChapeta = chapeta.trim();
    final birthDateIso = fechaNacimiento.toIso8601String().split('T').first;
    final genderCode = sexo == 'Macho' ? 'MACHO' : 'HEMBRA';

    final token = _optionalToken;
    if (token != null && !AppSession.isOfflineSession) {
      try {
        final farms = await ApiClient.get('/api/v1/farms', token: token);
        if (farms is! List || farms.isEmpty) {
          throw const ApiException(
            403,
            'Tu cuenta no tiene una finca asignada. Contacta al administrador.',
          );
        }
        final typedFarms = farms
            .whereType()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        final farm = typedFarms.firstWhere(
          (f) => f['id'] == AppSession.farmId,
          orElse: () => typedFarms.first,
        );
        final response = await ApiClient.post('/api/v1/animals', {
          'farm_id': farm['id'] as int,
          'tag_id': cleanChapeta,
          'gender': genderCode,
          'birth_date': birthDateIso,
          'breed': raza,
          'current_weight': pesoKg,
          if (loteId != null) 'lote_id': loteId,
        }, token: token);
        final created = AnimalRecord.fromJson(response);
        final current = await _readAnimalsCache();
        await _saveAnimalsCache([created, ...current]);
        return AnimalCreateResult(animal: created, queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final resolvedFarmId = AppSession.farmId ?? 1;
    final payload = <String, dynamic>{
      'farm_id': resolvedFarmId,
      'tag_id': cleanChapeta,
      'gender': genderCode,
      'birth_date': birthDateIso,
      'breed': raza,
      'current_weight': pesoKg,
      if (loteId != null) 'lote_id': loteId,
    };

    final localId = -DateTime.now().microsecondsSinceEpoch;
    final queueItem = SyncQueueItem(
      localId: 'animal_$localId',
      module: 'animales',
      endpoint: '/api/v1/animals',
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

    final localAnimal = AnimalRecord(
      id: localId,
      chapeta: cleanChapeta,
      raza: raza,
      sexo: sexo,
      fechaNacimiento: fechaNacimiento,
      pesoKg: pesoKg,
      estado: 'ACTIVO',
      loteId: loteId,
      isPendingSync: true,
    );

    final current = await _readAnimalsCache();
    await _saveAnimalsCache([localAnimal, ...current]);
    return AnimalCreateResult(animal: localAnimal, queuedOffline: true);
  }

  @override
  Future<AnimalUpdateResult> updateAnimal(
    int id, {
    required String chapeta,
    required String raza,
    required String sexo,
    required DateTime fechaNacimiento,
    required double pesoKg,
  }) async {
    final cleanChapeta = chapeta.trim();
    final birthDateIso = fechaNacimiento.toIso8601String().split('T').first;
    final genderCode = sexo == 'Macho' ? 'MACHO' : 'HEMBRA';
    final payload = <String, dynamic>{
      'tag_id': cleanChapeta,
      'gender': genderCode,
      'birth_date': birthDateIso,
      'breed': raza,
      'current_weight': pesoKg,
    };

    final current = await _readAnimalsCache();

    if (id < 0) {
      final updatedLocal = AnimalRecord(
        id: id,
        chapeta: cleanChapeta,
        raza: raza,
        sexo: sexo,
        fechaNacimiento: fechaNacimiento,
        pesoKg: pesoKg,
        isPendingSync: true,
      );
      await _saveAnimalsCache([
        for (final a in current) a.id == id ? updatedLocal : a,
      ]);
      return AnimalUpdateResult(animal: updatedLocal, queuedOffline: true);
    }

    final token = _optionalToken;
    if (token != null && !AppSession.isOfflineSession) {
      try {
        final response = await ApiClient.patch(
          '/api/v1/animals/$id',
          payload,
          token: token,
        );
        final updated = AnimalRecord.fromJson(response);
        await _saveAnimalsCache([
          for (final a in current) a.id == id ? updated : a,
        ]);
        return AnimalUpdateResult(animal: updated, queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final queueItem = SyncQueueItem(
      localId: 'animal_upd_${id}_$stamp',
      module: 'animales',
      endpoint: '/api/v1/animals/$id',
      method: 'PATCH',
      payload: payload,
      createdAtIso: DateTime.now().toUtc().toIso8601String(),
    );

    final validation = SyncPayloadValidator.validate(queueItem);
    if (!validation.isValid) {
      throw ApiException(
        422,
        validation.errorMessage ?? 'Datos invalidos para actualizar sin conexion.',
      );
    }

    await _queueStore.enqueue(queueItem);

    final existing = current.cast<AnimalRecord?>().firstWhere(
          (a) => a?.id == id,
          orElse: () => null,
        );
    final updatedLocal = AnimalRecord(
      id: id,
      chapeta: cleanChapeta,
      raza: raza,
      sexo: sexo,
      fechaNacimiento: fechaNacimiento,
      pesoKg: pesoKg,
      estado: existing?.estado ?? 'ACTIVO',
      loteId: existing?.loteId,
      isPendingSync: true,
    );
    await _saveAnimalsCache([
      for (final a in current) a.id == id ? updatedLocal : a,
    ]);
    return AnimalUpdateResult(animal: updatedLocal, queuedOffline: true);
  }

  @override
  Future<AnimalDeleteResult> deleteAnimal(int id) async {
    final current = await _readAnimalsCache();
    final updated = current.where((a) => a.id != id).toList();

    if (id < 0) {
      await _saveAnimalsCache(updated);
      return const AnimalDeleteResult(queuedOffline: true);
    }

    final token = _requiredToken;
    if (!AppSession.isOfflineSession) {
      try {
        await ApiClient.delete('/api/v1/animals/$id', token: token);
        await _saveAnimalsCache(updated);
        return const AnimalDeleteResult(queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final queueItem = SyncQueueItem(
      localId: 'animal_del_${id}_$stamp',
      module: 'animales',
      endpoint: '/api/v1/animals/$id',
      method: 'DELETE',
      payload: const {},
      createdAtIso: DateTime.now().toUtc().toIso8601String(),
    );
    await _queueStore.enqueue(queueItem);
    await _saveAnimalsCache(updated);
    return const AnimalDeleteResult(queuedOffline: true);
  }
}

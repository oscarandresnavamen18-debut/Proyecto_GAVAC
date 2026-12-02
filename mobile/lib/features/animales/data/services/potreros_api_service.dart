import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/local_sync_queue_store.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/sync/models/sync_queue_item.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/sync/validators/sync_payload_validator.dart';
import '../../../../core/utils/date_format.dart';

class PotreroSaveResult {
  const PotreroSaveResult({
    required this.potrero,
    required this.queuedOffline,
  });

  final Potrero potrero;
  final bool queuedOffline;
}

class MovimientoCreateResult {
  const MovimientoCreateResult({
    required this.movimientos,
    required this.queuedOffline,
  });

  final List<MovimientoPotrero> movimientos;
  final bool queuedOffline;
}

class SalidaCreateResult {
  const SalidaCreateResult({
    required this.salida,
    required this.queuedOffline,
  });

  final SalidaAnimal salida;
  final bool queuedOffline;
}

class SalidaDeleteResult {
  const SalidaDeleteResult({
    required this.queuedOffline,
  });

  final bool queuedOffline;
}

/// Potrero o lote de la finca.
class Potrero {
  const Potrero({
    required this.id,
    required this.nombre,
    this.descripcion,
    this.areaHectareas,
    this.activo = true,
    this.animales = 0,
    this.isPendingSync = false,
  });

  factory Potrero.fromJson(Map<String, dynamic> json) => Potrero(
        id: json['id'] as int,
        nombre: (json['name'] ?? json['nombre']) as String? ?? '',
        descripcion: (json['description'] ?? json['descripcion']) as String?,
        areaHectareas:
            ((json['area_hectares'] ?? json['areaHectareas']) as num?)
                ?.toDouble(),
        activo: (json['is_active'] ?? json['activo']) as bool? ?? true,
        animales: (json['animal_count'] ?? json['animales']) as int? ?? 0,
        isPendingSync: json['is_pending_sync'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': nombre,
        'description': descripcion,
        'area_hectares': areaHectareas,
        'is_active': activo,
        'animal_count': animales,
        'is_pending_sync': isPendingSync,
      };

  final int id;
  final String nombre;
  final String? descripcion;
  final double? areaHectareas;
  final bool activo;
  // Animales que estan hoy en el potrero.
  final int animales;
  final bool isPendingSync;
}

/// Paso de un animal de un potrero a otro.
class MovimientoPotrero {
  const MovimientoPotrero({
    required this.id,
    required this.animalId,
    required this.chapeta,
    required this.fecha,
    this.desde,
    this.hacia,
    this.notas,
    this.registradoPor,
  });

  factory MovimientoPotrero.fromJson(Map<String, dynamic> json) =>
      MovimientoPotrero(
        id: json['id'] as int,
        animalId: (json['animal_id'] ?? json['animalId']) as int? ?? 0,
        chapeta: (json['animal_tag'] ?? json['chapeta']) as String? ?? '',
        fecha: parseApiDate(json['moved_at'] ?? json['fecha']) ?? DateTime.now(),
        desde: (json['from_lot_name'] ?? json['desde']) as String?,
        hacia: (json['to_lot_name'] ?? json['hacia']) as String?,
        notas: (json['notes'] ?? json['notas']) as String?,
        registradoPor:
            (json['created_by_name'] ?? json['registradoPor']) as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'animal_id': animalId,
        'animal_tag': chapeta,
        'moved_at': isoDate(fecha),
        'from_lot_name': desde,
        'to_lot_name': hacia,
        'notes': notas,
        'created_by_name': registradoPor,
      };

  final int id;
  final int animalId;
  final String chapeta;
  final DateTime fecha;
  // null = sin potrero.
  final String? desde;
  final String? hacia;
  final String? notas;
  final String? registradoPor;
}

/// Venta o muerte de un animal.
class SalidaAnimal {
  const SalidaAnimal({
    required this.id,
    required this.animalId,
    required this.chapeta,
    required this.tipo,
    required this.fecha,
    this.nombreAnimal,
    this.precio,
    this.comprador,
    this.causa,
    this.notas,
    this.potrero,
    this.registradoPor,
    this.isPendingSync = false,
  });

  factory SalidaAnimal.fromJson(Map<String, dynamic> json) => SalidaAnimal(
        id: json['id'] as int,
        animalId: (json['animal_id'] ?? json['animalId']) as int? ?? 0,
        chapeta: (json['animal_tag'] ?? json['chapeta']) as String? ?? '',
        nombreAnimal:
            (json['animal_name'] ?? json['nombreAnimal']) as String?,
        tipo: (json['exit_type'] ?? json['tipo']) as String? ?? 'VENTA',
        fecha: parseApiDate(json['exit_date'] ?? json['fecha']) ?? DateTime.now(),
        precio: ((json['price'] ?? json['precio']) as num?)?.toDouble(),
        comprador: (json['buyer'] ?? json['comprador']) as String?,
        causa: (json['cause'] ?? json['causa']) as String?,
        notas: (json['notes'] ?? json['notas']) as String?,
        potrero: (json['lot_name'] ?? json['potrero']) as String?,
        registradoPor:
            (json['created_by_name'] ?? json['registradoPor']) as String?,
        isPendingSync: json['is_pending_sync'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'animal_id': animalId,
        'animal_tag': chapeta,
        'animal_name': nombreAnimal,
        'exit_type': tipo,
        'exit_date': isoDate(fecha),
        'price': precio,
        'buyer': comprador,
        'cause': causa,
        'notes': notas,
        'lot_name': potrero,
        'created_by_name': registradoPor,
        'is_pending_sync': isPendingSync,
      };

  final int id;
  final int animalId;
  final String chapeta;
  final String? nombreAnimal;
  // VENTA o MUERTE.
  final String tipo;
  final DateTime fecha;
  final double? precio;
  final String? comprador;
  final String? causa;
  final String? notas;
  final String? potrero;
  final String? registradoPor;
  final bool isPendingSync;

  bool get esVenta => tipo == 'VENTA';
  String get tipoTexto => esVenta ? 'Venta' : 'Muerte';
}

abstract interface class PotrerosRepository {
  Future<List<Potrero>> listPotreros({bool incluirInactivos = false});
  Future<PotreroSaveResult> crearPotrero({
    required String nombre,
    String? descripcion,
    double? areaHectareas,
  });
  Future<PotreroSaveResult> actualizarPotrero(
    int id, {
    String? nombre,
    String? descripcion,
    double? areaHectareas,
    bool? activo,
  });

  /// Mueve los animales al potrero [destinoId] (null = sin potrero).
  Future<MovimientoCreateResult> moverAnimales({
    required List<int> animalIds,
    required int? destinoId,
    required DateTime fecha,
    String? notas,
  });
  Future<List<MovimientoPotrero>> listMovimientos({int? animalId});

  Future<SalidaCreateResult> registrarSalida({
    required int animalId,
    required String tipo,
    required DateTime fecha,
    double? precio,
    String? comprador,
    String? causa,
    String? notas,
  });
  Future<List<SalidaAnimal>> listSalidas();
  Future<SalidaDeleteResult> anularSalida(int id);
  Future<int> pendingQueueCount();
  Future<SyncBatchSummary> syncPending();
}

class PotrerosApiService implements PotrerosRepository {
  const PotrerosApiService({
    this._queueStore = const LocalSyncQueueStore(),
    this._syncEngine,
  });

  final LocalSyncQueueStore _queueStore;
  final SyncEngine? _syncEngine;

  SyncEngine get _engine => _syncEngine ?? SyncEngine(store: _queueStore);

  String get _farmSuffix => AppSession.farmId?.toString() ?? 'default';
  String get _lotsCacheKey => 'gavac_lots_farm_$_farmSuffix';
  String get _movementsCacheKey => 'gavac_movements_farm_$_farmSuffix';
  String get _exitsCacheKey => 'gavac_exits_farm_$_farmSuffix';

  String? get _optionalToken {
    final token = AppSession.accessToken;
    if (token == null || token.isEmpty) return null;
    return token;
  }

  String get _requiredToken {
    final token = _optionalToken;
    if (token == null) {
      throw const ApiException(401, 'Inicia sesion para continuar.');
    }
    return token;
  }

  Future<void> _saveListCache<T>(
    String key,
    List<T> items,
    Map<String, dynamic> Function(T) toJson,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(milliseconds: 250));
      await prefs.setString(key, jsonEncode(items.map(toJson).toList()));
    } catch (_) {}
  }

  Future<List<T>> _readListCache<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(milliseconds: 250));
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      final out = <T>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) out.add(fromJson(entry));
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  List<T> _list<T>(Object? data, T Function(Map<String, dynamic>) parse) {
    if (data is! List) {
      throw const FormatException(
        'El servidor devolvio una respuesta no valida.',
      );
    }
    return data
        .whereType<Map>()
        .map((e) => parse(Map<String, dynamic>.from(e)))
        .toList();
  }

  String? _clean(String? text) {
    final value = text?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  @override
  Future<int> pendingQueueCount() async {
    try {
      final all = await _queueStore
          .getAll()
          .timeout(const Duration(milliseconds: 250));
      var count = 0;
      for (final item in all) {
        if (item.module == 'potreros' && item.status != SyncItemStatus.synced) {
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
  Future<List<Potrero>> listPotreros({bool incluirInactivos = false}) async {
    final token = _optionalToken;
    if (token == null) {
      final cached = await _readListCache(_lotsCacheKey, Potrero.fromJson);
      if (cached.isNotEmpty) {
        return incluirInactivos ? cached : cached.where((p) => p.activo).toList();
      }
      throw const ApiException(401, 'Inicia sesion para continuar.');
    }
    try {
      final raw = await ApiClient.get(
        '/api/v1/lots${incluirInactivos ? '?incluir_inactivos=true' : ''}',
        token: token,
      );
      final items = _list(raw, Potrero.fromJson);
      await _saveListCache(_lotsCacheKey, items, (p) => p.toJson());
      return items;
    } on ApiException catch (error) {
      if (error.statusCode == 0 || AppSession.isOfflineSession) {
        final cached = await _readListCache(_lotsCacheKey, Potrero.fromJson);
        if (cached.isNotEmpty) {
          return incluirInactivos
              ? cached
              : cached.where((p) => p.activo).toList();
        }
      }
      rethrow;
    }
  }

  @override
  Future<PotreroSaveResult> crearPotrero({
    required String nombre,
    String? descripcion,
    double? areaHectareas,
  }) async {
    final cleanName = nombre.trim();
    final cleanDesc = _clean(descripcion);
    final payload = <String, dynamic>{
      'nombre': cleanName,
      if (cleanDesc != null) 'descripcion': cleanDesc,
      if (areaHectareas != null) 'area_hectareas': areaHectareas,
    };

    final token = _optionalToken;
    if (token != null && !AppSession.isOfflineSession) {
      try {
        final res = await ApiClient.post('/api/v1/lots', payload, token: token);
        final created = Potrero.fromJson(res);
        final current = await _readListCache(_lotsCacheKey, Potrero.fromJson);
        await _saveListCache(_lotsCacheKey, [created, ...current], (p) => p.toJson());
        return PotreroSaveResult(potrero: created, queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final localId = -DateTime.now().microsecondsSinceEpoch;
    final item = SyncQueueItem(
      localId: 'potrero_$localId',
      module: 'potreros',
      endpoint: '/api/v1/lots',
      method: 'POST',
      payload: payload,
      createdAtIso: DateTime.now().toUtc().toIso8601String(),
    );
    final validation = SyncPayloadValidator.validate(item);
    if (!validation.isValid) {
      throw ApiException(
        422,
        validation.errorMessage ?? 'Datos invalidos para guardar sin conexion.',
      );
    }
    await _queueStore.enqueue(item);

    final localPotrero = Potrero(
      id: localId,
      nombre: cleanName,
      descripcion: cleanDesc,
      areaHectareas: areaHectareas,
      activo: true,
      animales: 0,
      isPendingSync: true,
    );
    final current = await _readListCache(_lotsCacheKey, Potrero.fromJson);
    await _saveListCache(_lotsCacheKey, [localPotrero, ...current], (p) => p.toJson());
    return PotreroSaveResult(potrero: localPotrero, queuedOffline: true);
  }

  @override
  Future<PotreroSaveResult> actualizarPotrero(
    int id, {
    String? nombre,
    String? descripcion,
    double? areaHectareas,
    bool? activo,
  }) async {
    final payload = <String, dynamic>{
      if (nombre != null) 'nombre': nombre.trim(),
      if (descripcion != null) 'descripcion': descripcion,
      if (areaHectareas != null) 'area_hectareas': areaHectareas,
      if (activo != null) 'is_active': activo,
    };

    final current = await _readListCache(_lotsCacheKey, Potrero.fromJson);
    final existing = current.cast<Potrero?>().firstWhere(
          (p) => p?.id == id,
          orElse: () => null,
        );

    if (id < 0) {
      final updatedLocal = Potrero(
        id: id,
        nombre: nombre?.trim().isNotEmpty == true
            ? nombre!.trim()
            : (existing?.nombre ?? ''),
        descripcion: descripcion ?? existing?.descripcion,
        areaHectareas: areaHectareas ?? existing?.areaHectareas,
        activo: activo ?? existing?.activo ?? true,
        animales: existing?.animales ?? 0,
        isPendingSync: true,
      );
      await _saveListCache(
        _lotsCacheKey,
        [for (final p in current) p.id == id ? updatedLocal : p],
        (p) => p.toJson(),
      );
      return PotreroSaveResult(potrero: updatedLocal, queuedOffline: true);
    }

    final token = _optionalToken;
    if (token != null && !AppSession.isOfflineSession) {
      try {
        final res = await ApiClient.patch(
          '/api/v1/lots/$id',
          payload,
          token: token,
        );
        final updated = Potrero.fromJson(res);
        await _saveListCache(
          _lotsCacheKey,
          [for (final p in current) p.id == id ? updated : p],
          (p) => p.toJson(),
        );
        return PotreroSaveResult(potrero: updated, queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    await _queueStore.enqueue(
      SyncQueueItem(
        localId: 'potrero_upd_${id}_$stamp',
        module: 'potreros',
        endpoint: '/api/v1/lots/$id',
        method: 'PATCH',
        payload: payload.isEmpty ? {'id': id} : payload,
        createdAtIso: DateTime.now().toUtc().toIso8601String(),
      ),
    );

    final updatedLocal = Potrero(
      id: id,
      nombre: nombre?.trim().isNotEmpty == true
          ? nombre!.trim()
          : (existing?.nombre ?? ''),
      descripcion: descripcion ?? existing?.descripcion,
      areaHectareas: areaHectareas ?? existing?.areaHectareas,
      activo: activo ?? existing?.activo ?? true,
      animales: existing?.animales ?? 0,
      isPendingSync: true,
    );
    await _saveListCache(
      _lotsCacheKey,
      [for (final p in current) p.id == id ? updatedLocal : p],
      (p) => p.toJson(),
    );
    return PotreroSaveResult(potrero: updatedLocal, queuedOffline: true);
  }

  @override
  Future<MovimientoCreateResult> moverAnimales({
    required List<int> animalIds,
    required int? destinoId,
    required DateTime fecha,
    String? notas,
  }) async {
    final cleanNotes = _clean(notas);
    final payload = <String, dynamic>{
      'animal_ids': animalIds,
      'lote_destino_id': destinoId,
      'fecha': isoDate(fecha),
      if (cleanNotes != null) 'notas': cleanNotes,
    };

    final token = _optionalToken;
    if (token != null && !AppSession.isOfflineSession) {
      try {
        final raw = await ApiClient.postAction(
          '/api/v1/lots/move',
          payload,
          token: token,
        );
        final items = _list(raw, MovimientoPotrero.fromJson);
        final current =
            await _readListCache(_movementsCacheKey, MovimientoPotrero.fromJson);
        await _saveListCache(
          _movementsCacheKey,
          [...items, ...current],
          (m) => m.toJson(),
        );
        return MovimientoCreateResult(movimientos: items, queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final stamp = DateTime.now().microsecondsSinceEpoch;
    final queueItem = SyncQueueItem(
      localId: 'mov_potrero_$stamp',
      module: 'potreros',
      endpoint: '/api/v1/lots/move',
      method: 'POST',
      payload: payload,
      createdAtIso: DateTime.now().toUtc().toIso8601String(),
    );
    final validation = SyncPayloadValidator.validate(queueItem);
    if (!validation.isValid) {
      throw ApiException(
        422,
        validation.errorMessage ?? 'Datos invalidos para mover sin conexion.',
      );
    }
    await _queueStore.enqueue(queueItem);

    final lots = await _readListCache(_lotsCacheKey, Potrero.fromJson);
    final destName = lots
        .cast<Potrero?>()
        .firstWhere((p) => p?.id == destinoId, orElse: () => null)
        ?.nombre;

    final localMoves = [
      for (var i = 0; i < animalIds.length; i++)
        MovimientoPotrero(
          id: -(stamp + i),
          animalId: animalIds[i],
          chapeta: 'Animal #${animalIds[i]}',
          fecha: fecha,
          hacia: destName,
          notas: cleanNotes,
        ),
    ];
    final current =
        await _readListCache(_movementsCacheKey, MovimientoPotrero.fromJson);
    await _saveListCache(
      _movementsCacheKey,
      [...localMoves, ...current],
      (m) => m.toJson(),
    );
    return MovimientoCreateResult(movimientos: localMoves, queuedOffline: true);
  }

  @override
  Future<List<MovimientoPotrero>> listMovimientos({int? animalId}) async {
    final token = _optionalToken;
    if (token == null) {
      final cached = await _readListCache(
        _movementsCacheKey,
        MovimientoPotrero.fromJson,
      );
      if (cached.isNotEmpty) {
        return animalId == null
            ? cached
            : cached.where((m) => m.animalId == animalId).toList();
      }
      throw const ApiException(401, 'Inicia sesion para continuar.');
    }
    try {
      final raw = await ApiClient.get(
        '/api/v1/lots/movements${animalId == null ? '' : '?animal_id=$animalId'}',
        token: token,
      );
      final items = _list(raw, MovimientoPotrero.fromJson);
      if (animalId == null) {
        await _saveListCache(
          _movementsCacheKey,
          items,
          (m) => m.toJson(),
        );
      }
      return items;
    } on ApiException catch (error) {
      if (error.statusCode == 0 || AppSession.isOfflineSession) {
        final cached = await _readListCache(
          _movementsCacheKey,
          MovimientoPotrero.fromJson,
        );
        if (cached.isNotEmpty) {
          return animalId == null
              ? cached
              : cached.where((m) => m.animalId == animalId).toList();
        }
      }
      rethrow;
    }
  }

  @override
  Future<SalidaCreateResult> registrarSalida({
    required int animalId,
    required String tipo,
    required DateTime fecha,
    double? precio,
    String? comprador,
    String? causa,
    String? notas,
  }) async {
    final cleanBuyer = _clean(comprador);
    final cleanCause = _clean(causa);
    final cleanNotes = _clean(notas);
    final payload = <String, dynamic>{
      'animal_id': animalId,
      'tipo': tipo,
      'fecha': isoDate(fecha),
      if (precio != null) 'precio': precio,
      if (cleanBuyer != null) 'comprador': cleanBuyer,
      if (cleanCause != null) 'causa': cleanCause,
      if (cleanNotes != null) 'notas': cleanNotes,
    };

    final token = _optionalToken;
    if (token != null && !AppSession.isOfflineSession) {
      try {
        final res = await ApiClient.post(
          '/api/v1/exits',
          payload,
          token: token,
        );
        final created = SalidaAnimal.fromJson(res);
        final current =
            await _readListCache(_exitsCacheKey, SalidaAnimal.fromJson);
        await _saveListCache(
          _exitsCacheKey,
          [created, ...current],
          (s) => s.toJson(),
        );
        return SalidaCreateResult(salida: created, queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final localId = -DateTime.now().microsecondsSinceEpoch;
    final queueItem = SyncQueueItem(
      localId: 'salida_$localId',
      module: 'potreros',
      endpoint: '/api/v1/exits',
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

    final localSalida = SalidaAnimal(
      id: localId,
      animalId: animalId,
      chapeta: 'Animal #$animalId',
      tipo: tipo,
      fecha: fecha,
      precio: precio,
      comprador: cleanBuyer,
      causa: cleanCause,
      notas: cleanNotes,
      isPendingSync: true,
    );
    final current = await _readListCache(_exitsCacheKey, SalidaAnimal.fromJson);
    await _saveListCache(
      _exitsCacheKey,
      [localSalida, ...current],
      (s) => s.toJson(),
    );
    return SalidaCreateResult(salida: localSalida, queuedOffline: true);
  }

  @override
  Future<List<SalidaAnimal>> listSalidas() async {
    final token = _optionalToken;
    if (token == null) {
      final cached = await _readListCache(_exitsCacheKey, SalidaAnimal.fromJson);
      if (cached.isNotEmpty) return cached;
      throw const ApiException(401, 'Inicia sesion para continuar.');
    }
    try {
      final raw = await ApiClient.get('/api/v1/exits', token: token);
      final items = _list(raw, SalidaAnimal.fromJson);
      await _saveListCache(_exitsCacheKey, items, (s) => s.toJson());
      return items;
    } on ApiException catch (error) {
      if (error.statusCode == 0 || AppSession.isOfflineSession) {
        final cached = await _readListCache(_exitsCacheKey, SalidaAnimal.fromJson);
        if (cached.isNotEmpty) return cached;
      }
      rethrow;
    }
  }

  @override
  Future<SalidaDeleteResult> anularSalida(int id) async {
    final current = await _readListCache(_exitsCacheKey, SalidaAnimal.fromJson);
    final updated = current.where((s) => s.id != id).toList();

    if (id < 0) {
      await _saveListCache(_exitsCacheKey, updated, (s) => s.toJson());
      return const SalidaDeleteResult(queuedOffline: true);
    }

    final token = _requiredToken;
    if (!AppSession.isOfflineSession) {
      try {
        await ApiClient.delete('/api/v1/exits/$id', token: token);
        await _saveListCache(_exitsCacheKey, updated, (s) => s.toJson());
        return const SalidaDeleteResult(queuedOffline: false);
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    await _queueStore.enqueue(
      SyncQueueItem(
        localId: 'salida_del_${id}_$stamp',
        module: 'potreros',
        endpoint: '/api/v1/exits/$id',
        method: 'DELETE',
        payload: const {},
        createdAtIso: DateTime.now().toUtc().toIso8601String(),
      ),
    );
    await _saveListCache(_exitsCacheKey, updated, (s) => s.toJson());
    return const SalidaDeleteResult(queuedOffline: true);
  }
}

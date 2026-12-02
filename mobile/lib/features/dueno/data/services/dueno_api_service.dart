import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/local_sync_queue_store.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/sync/models/sync_queue_item.dart';
import '../models/dueno_models.dart';

abstract interface class DuenoRepository {
  Future<DuenoSummary> getSummary();
  Future<List<AdministradorModel>> listAdministradores();
  Future<AdministradorModel> createAdministrador({
    required String fullName,
    required String email,
    required String password,
    required List<int> farmIds,
    required List<String> permissions,
  });
  Future<AdministradorModel> updateAdministrador({
    required int id,
    String? fullName,
    String? email,
    bool? isActive,
    List<int>? farmIds,
    List<String>? permissions,
  });

  Future<List<FincaDuenoModel>> listFincas();
  Future<FincaDuenoModel> createFinca({
    required String name,
    required String location,
  });
  Future<FincaDuenoModel> updateFinca({
    required int id,
    String? name,
    String? location,
    bool? isActive,
  });

  Future<List<UsuarioDuenoModel>> listUsuarios();
  Future<UsuarioDuenoModel> createUsuario({
    required String fullName,
    required String email,
    required String password,
    required String role,
    required List<int> farmIds,
    required List<String> permissions,
  });
  Future<UsuarioDuenoModel> updateUsuario({
    required int id,
    String? fullName,
    String? email,
    String? role,
    bool? isActive,
    List<int>? farmIds,
    List<String>? permissions,
  });

  Future<void> asignarFinca({
    required int userId,
    required int farmId,
  });
  Future<void> retirarFinca({
    required int userId,
    required int farmId,
  });
}

class DuenoApiService implements DuenoRepository {
  const DuenoApiService({LocalSyncQueueStore? queueStore})
      : _queueStore = queueStore ?? const LocalSyncQueueStore();

  static const _summaryKey = 'gavac_cache_dueno_summary_v1';
  static const _adminsKey = 'gavac_cache_dueno_admins_v1';
  static const _fincasKey = 'gavac_cache_dueno_fincas_v1';
  static const _usuariosKey = 'gavac_cache_dueno_usuarios_v1';

  final LocalSyncQueueStore _queueStore;

  String get _token {
    final token = AppSession.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException(
        401,
        'Sesión vencida. Inicia sesión como Dueño.',
      );
    }
    return token;
  }

  Map<String, dynamic> _asMap(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), v));
    }
    return const {};
  }

  List _extractMaps(Object? raw) {
    if (raw is! List) return const [];
    final out = [];
    for (final item in raw) {
      if (item is Map) {
        out.add(_asMap(item));
      }
    }
    return out;
  }

  Future<void> _saveJson(String key, Object value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(value));
    } catch (_) {}
  }

  Future<Object?> _readJson(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return null;
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> _enqueue({
    required String endpoint,
    required String method,
    required Map<String, dynamic> payload,
  }) async {
    final now = DateTime.now().toUtc();
    await _queueStore.enqueue(
      SyncQueueItem(
        localId: 'dueno_${method.toLowerCase()}_${now.millisecondsSinceEpoch}',
        module: 'dueno',
        endpoint: endpoint,
        method: method,
        payload: payload,
        createdAtIso: now.toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> _summaryToJson(DuenoSummary s) => {
        'total_fincas': s.totalFincas,
        'total_administradores': s.totalAdministradores,
        'total_usuarios': s.totalUsuarios,
        'fincas_asignadas': s.fincasAsignadasCount,
      };

  Map<String, dynamic> _adminToJson(AdministradorModel a) => {
        'id': a.id,
        'email': a.email,
        'full_name': a.fullName,
        'is_active': a.isActive,
        'farm_ids': a.farmIds,
        'farm_names': a.farmNames,
        'module_permissions': a.modulePermissions,
      };

  Map<String, dynamic> _fincaToJson(FincaDuenoModel f) => {
        'id': f.id,
        'name': f.name,
        'location': f.location,
        'owner_id': f.ownerId,
        'is_active': f.isActive,
        'assigned_admins': f.assignedAdmins,
        'assigned_users': f.assignedUsers,
      };

  Map<String, dynamic> _usuarioToJson(UsuarioDuenoModel u) => {
        'id': u.id,
        'email': u.email,
        'full_name': u.fullName,
        'role': u.role,
        'is_active': u.isActive,
        'farm_ids': u.farmIds,
        'farm_names': u.farmNames,
        'permissions': u.permissions,
      };

  @override
  Future<DuenoSummary> getSummary() async {
    final token = _token;
    if (AppSession.isOfflineSession) {
      final cached = await _readJson(_summaryKey);
      if (cached is Map) return DuenoSummary.fromJson(_asMap(cached));
    }
    try {
      final res = await ApiClient.get('/api/v1/owner/summary', token: token);
      if (res is Map) {
        final summary = DuenoSummary.fromJson(_asMap(res));
        await _saveJson(_summaryKey, _summaryToJson(summary));
        return summary;
      }
    } on ApiException catch (error) {
      if (error.statusCode == 0 || AppSession.isOfflineSession) {
        final cached = await _readJson(_summaryKey);
        if (cached is Map) return DuenoSummary.fromJson(_asMap(cached));
      }
      rethrow;
    } catch (_) {}
    return const DuenoSummary(
      totalFincas: 0,
      totalAdministradores: 0,
      totalUsuarios: 0,
      fincasAsignadasCount: 0,
    );
  }

  @override
  Future<List<AdministradorModel>> listAdministradores() async {
    final token = _token;
    if (AppSession.isOfflineSession) {
      final cached = await _readJson(_adminsKey);
      return List.of(_extractMaps(cached).map((m) => AdministradorModel.fromJson(m))).cast<AdministradorModel>();
    }
    try {
      final res = await ApiClient.get('/api/v1/owner/admins', token: token);
      if (res is List) {
        final list =
            List.of(_extractMaps(res).map((m) => AdministradorModel.fromJson(m))).cast<AdministradorModel>();
        await _saveJson(_adminsKey, list.map((e) => _adminToJson(e)).toList());
        return list;
      }
    } on ApiException catch (error) {
      if (error.statusCode == 0 || AppSession.isOfflineSession) {
        final cached = await _readJson(_adminsKey);
        return List.of(_extractMaps(cached).map((m) => AdministradorModel.fromJson(m))).cast<AdministradorModel>();
      }
      rethrow;
    } catch (_) {}
    return const [];
  }

  @override
  Future<AdministradorModel> createAdministrador({
    required String fullName,
    required String email,
    required String password,
    required List<int> farmIds,
    required List<String> permissions,
  }) async {
    final token = _token;
    final payload = <String, dynamic>{
      'full_name': fullName,
      'email': email,
      'password': password,
      'farm_ids': farmIds,
      'module_permissions': permissions,
    };
    if (!AppSession.isOfflineSession) {
      try {
        final res = await ApiClient.post(
          '/api/v1/owner/admins',
          payload,
          token: token,
        );
        final created = AdministradorModel.fromJson(_asMap(res));
        final existing = await listAdministradores();
        await _saveJson(
          _adminsKey,
          [_adminToJson(created), ...existing.map(_adminToJson)],
        );
        return created;
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }
    await _enqueue(
      endpoint: '/api/v1/owner/admins',
      method: 'POST',
      payload: payload,
    );
    final local = AdministradorModel(
      id: -DateTime.now().millisecondsSinceEpoch,
      email: email,
      fullName: fullName,
      isActive: true,
      farmIds: farmIds,
      farmNames: const [],
      modulePermissions: permissions,
    );
    final cached = await _readJson(_adminsKey);
    final current =
        List.of(_extractMaps(cached).map((m) => AdministradorModel.fromJson(m))).cast<AdministradorModel>();
    await _saveJson(
      _adminsKey,
      [_adminToJson(local), ...current.map(_adminToJson)],
    );
    return local;
  }

  @override
  Future<AdministradorModel> updateAdministrador({
    required int id,
    String? fullName,
    String? email,
    bool? isActive,
    List<int>? farmIds,
    List<String>? permissions,
  }) async {
    final token = _token;
    final payload = <String, dynamic>{
      if (fullName != null) 'full_name': fullName,
      if (email != null) 'email': email,
      if (isActive != null) 'is_active': isActive,
      if (farmIds != null) 'farm_ids': farmIds,
      if (permissions != null) 'module_permissions': permissions,
    };
    if (!AppSession.isOfflineSession) {
      try {
        final res = await ApiClient.patch(
          '/api/v1/owner/admins/$id',
          payload,
          token: token,
        );
        return AdministradorModel.fromJson(_asMap(res));
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }
    await _enqueue(
      endpoint: '/api/v1/owner/admins/$id',
      method: 'PATCH',
      payload: payload,
    );
    return AdministradorModel(
      id: id,
      email: email ?? '',
      fullName: fullName ?? 'Administrador',
      isActive: isActive ?? true,
      farmIds: farmIds ?? const [],
      farmNames: const [],
      modulePermissions: permissions ?? const [],
    );
  }

  @override
  Future<List<FincaDuenoModel>> listFincas() async {
    final token = _token;
    if (AppSession.isOfflineSession) {
      final cached = await _readJson(_fincasKey);
      return List.of(_extractMaps(cached).map((m) => FincaDuenoModel.fromJson(m))).cast<FincaDuenoModel>();
    }
    try {
      final res = await ApiClient.get('/api/v1/farms', token: token);
      if (res is List) {
        final list =
            List.of(_extractMaps(res).map((m) => FincaDuenoModel.fromJson(m))).cast<FincaDuenoModel>();
        await _saveJson(_fincasKey, list.map((e) => _fincaToJson(e)).toList());
        return list;
      }
    } on ApiException catch (error) {
      if (error.statusCode == 0 || AppSession.isOfflineSession) {
        final cached = await _readJson(_fincasKey);
        return List.of(_extractMaps(cached).map((m) => FincaDuenoModel.fromJson(m))).cast<FincaDuenoModel>();
      }
      rethrow;
    } catch (_) {}
    return const [];
  }

  @override
  Future<FincaDuenoModel> createFinca({
    required String name,
    required String location,
  }) async {
    final token = _token;
    final payload = <String, dynamic>{
      'nombre': name,
      'ubicacion': location,
    };
    if (!AppSession.isOfflineSession) {
      try {
        final res = await ApiClient.post(
          '/api/v1/farms',
          payload,
          token: token,
        );
        final created = FincaDuenoModel.fromJson(_asMap(res));
        final cached = await _readJson(_fincasKey);
        final current =
            List.of(_extractMaps(cached).map((m) => FincaDuenoModel.fromJson(m))).cast<FincaDuenoModel>();
        await _saveJson(
          _fincasKey,
          [_fincaToJson(created), ...current.map(_fincaToJson)],
        );
        return created;
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }
    await _enqueue(
      endpoint: '/api/v1/farms',
      method: 'POST',
      payload: payload,
    );
    final local = FincaDuenoModel(
      id: -DateTime.now().millisecondsSinceEpoch,
      name: name,
      location: location,
      ownerId: 1,
      isActive: true,
    );
    final cached = await _readJson(_fincasKey);
    final current =
        List.of(_extractMaps(cached).map((m) => FincaDuenoModel.fromJson(m))).cast<FincaDuenoModel>();
    await _saveJson(
      _fincasKey,
      [_fincaToJson(local), ...current.map(_fincaToJson)],
    );
    return local;
  }

  @override
  Future<FincaDuenoModel> updateFinca({
    required int id,
    String? name,
    String? location,
    bool? isActive,
  }) async {
    final token = _token;
    final payload = <String, dynamic>{
      if (name != null) 'nombre': name,
      if (location != null) 'ubicacion': location,
      if (isActive != null) 'is_active': isActive,
    };
    if (!AppSession.isOfflineSession) {
      try {
        final res = await ApiClient.patch(
          '/api/v1/farms/$id',
          payload,
          token: token,
        );
        return FincaDuenoModel.fromJson(_asMap(res));
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }
    await _enqueue(
      endpoint: '/api/v1/farms/$id',
      method: 'PATCH',
      payload: payload,
    );
    return FincaDuenoModel(
      id: id,
      name: name ?? 'Finca',
      location: location ?? 'Ubicación',
      ownerId: 1,
      isActive: isActive ?? true,
    );
  }

  @override
  Future<List<UsuarioDuenoModel>> listUsuarios() async {
    final token = _token;
    if (AppSession.isOfflineSession) {
      final cached = await _readJson(_usuariosKey);
      return List.of(_extractMaps(cached).map((m) => UsuarioDuenoModel.fromJson(m))).cast<UsuarioDuenoModel>();
    }
    try {
      final res = await ApiClient.get('/api/v1/owner/users', token: token);
      if (res is List) {
        final list =
            List.of(_extractMaps(res).map((m) => UsuarioDuenoModel.fromJson(m))).cast<UsuarioDuenoModel>();
        await _saveJson(_usuariosKey, list.map((e) => _usuarioToJson(e)).toList());
        return list;
      }
    } on ApiException catch (error) {
      if (error.statusCode == 0 || AppSession.isOfflineSession) {
        final cached = await _readJson(_usuariosKey);
        return List.of(_extractMaps(cached).map((m) => UsuarioDuenoModel.fromJson(m))).cast<UsuarioDuenoModel>();
      }
      rethrow;
    } catch (_) {}
    return const [];
  }

  @override
  Future<UsuarioDuenoModel> createUsuario({
    required String fullName,
    required String email,
    required String password,
    required String role,
    required List<int> farmIds,
    required List<String> permissions,
  }) async {
    final token = _token;
    final payload = <String, dynamic>{
      'full_name': fullName,
      'email': email,
      'password': password,
      'role': role,
      'farm_ids': farmIds,
      'permissions': permissions,
    };
    if (!AppSession.isOfflineSession) {
      try {
        final res = await ApiClient.post(
          '/api/v1/owner/users',
          payload,
          token: token,
        );
        final created = UsuarioDuenoModel.fromJson(_asMap(res));
        final cached = await _readJson(_usuariosKey);
        final current =
            List.of(_extractMaps(cached).map((m) => UsuarioDuenoModel.fromJson(m))).cast<UsuarioDuenoModel>();
        await _saveJson(
          _usuariosKey,
          [_usuarioToJson(created), ...current.map(_usuarioToJson)],
        );
        return created;
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }
    await _enqueue(
      endpoint: '/api/v1/owner/users',
      method: 'POST',
      payload: payload,
    );
    final local = UsuarioDuenoModel(
      id: -DateTime.now().millisecondsSinceEpoch,
      email: email,
      fullName: fullName,
      role: role,
      isActive: true,
      farmIds: farmIds,
      farmNames: const [],
      permissions: permissions,
    );
    final cached = await _readJson(_usuariosKey);
    final current =
        List.of(_extractMaps(cached).map((m) => UsuarioDuenoModel.fromJson(m))).cast<UsuarioDuenoModel>();
    await _saveJson(
      _usuariosKey,
      [_usuarioToJson(local), ...current.map(_usuarioToJson)],
    );
    return local;
  }

  @override
  Future<UsuarioDuenoModel> updateUsuario({
    required int id,
    String? fullName,
    String? email,
    String? role,
    bool? isActive,
    List<int>? farmIds,
    List<String>? permissions,
  }) async {
    final token = _token;
    final payload = <String, dynamic>{
      if (fullName != null) 'full_name': fullName,
      if (email != null) 'email': email,
      if (role != null) 'role': role,
      if (isActive != null) 'is_active': isActive,
      if (farmIds != null) 'farm_ids': farmIds,
      if (permissions != null) 'permissions': permissions,
    };
    if (!AppSession.isOfflineSession) {
      try {
        final res = await ApiClient.patch(
          '/api/v1/owner/users/$id',
          payload,
          token: token,
        );
        return UsuarioDuenoModel.fromJson(_asMap(res));
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }
    await _enqueue(
      endpoint: '/api/v1/owner/users/$id',
      method: 'PATCH',
      payload: payload,
    );
    return UsuarioDuenoModel(
      id: id,
      email: email ?? '',
      fullName: fullName ?? 'Usuario',
      role: role ?? 'TRABAJADOR',
      isActive: isActive ?? true,
      farmIds: farmIds ?? const [],
      farmNames: const [],
      permissions: permissions ?? const [],
    );
  }

  @override
  Future<void> asignarFinca({
    required int userId,
    required int farmId,
  }) async {
    final token = _token;
    final payload = <String, dynamic>{'user_id': userId, 'farm_id': farmId};
    if (!AppSession.isOfflineSession) {
      try {
        await ApiClient.post(
          '/api/v1/owner/assignments',
          payload,
          token: token,
        );
        return;
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }
    await _enqueue(
      endpoint: '/api/v1/owner/assignments',
      method: 'POST',
      payload: payload,
    );
  }

  @override
  Future<void> retirarFinca({
    required int userId,
    required int farmId,
  }) async {
    final token = _token;
    if (!AppSession.isOfflineSession) {
      try {
        await ApiClient.delete(
          '/api/v1/owner/assignments?user_id=$userId&farm_id=$farmId',
          token: token,
        );
        return;
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }
    await _enqueue(
      endpoint: '/api/v1/owner/assignments?user_id=$userId&farm_id=$farmId',
      method: 'DELETE',
      payload: const {},
    );
  }
}
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/local_sync_queue_store.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/sync/models/sync_queue_item.dart';
import '../models/finca_model.dart';
import '../models/usuario_model.dart';

class AdminApiService {
  static const _fincasCacheKey = 'gavac_cache_admin_fincas_v1';
  static const _usuariosCacheKey = 'gavac_cache_admin_usuarios_v1';
  static const LocalSyncQueueStore _queueStore = LocalSyncQueueStore();

  static String get _token {
    final token = AppSession.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException(
        401,
        'La sesión venció. Inicia sesión de nuevo.',
      );
    }
    return token;
  }

  static Map<String, dynamic> _asMap(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), v));
    }
    return const {};
  }

  static List _extractMaps(Object? raw) {
    if (raw is! List) return const [];
    final out = [];
    for (final item in raw) {
      if (item is Map) {
        out.add(_asMap(item));
      }
    }
    return out;
  }

  static Future<void> _saveFincasCache(List<AdminFincaModel> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _fincasCacheKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  static Future<List<AdminFincaModel>> _readFincasCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_fincasCacheKey);
      if (raw == null || raw.isEmpty) return const [];
      return _extractMaps(jsonDecode(raw))
          .map((m) => AdminFincaModel.fromJson(m)).cast<AdminFincaModel>().toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _saveUsuariosCache(List<AdminUsuarioModel> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _usuariosCacheKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  static Future<List<AdminUsuarioModel>> _readUsuariosCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_usuariosCacheKey);
      if (raw == null || raw.isEmpty) return const [];
      return _extractMaps(jsonDecode(raw))
          .map((m) => AdminUsuarioModel.fromJson(m)).cast<AdminUsuarioModel>().toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _enqueue({
    required String endpoint,
    required String method,
    required Map<String, dynamic> payload,
  }) async {
    final now = DateTime.now().toUtc();
    await _queueStore.enqueue(
      SyncQueueItem(
        localId: 'admin_${method.toLowerCase()}_${now.millisecondsSinceEpoch}',
        module: 'administracion',
        endpoint: endpoint,
        method: method,
        payload: payload,
        createdAtIso: now.toIso8601String(),
      ),
    );
  }

  static Future<List<AdminFincaModel>> listarFincas() async {
    final token = _token;
    if (AppSession.isOfflineSession) {
      return _readFincasCache();
    }
    try {
      final data = await ApiClient.get('/api/v1/farms', token: token);
      final rawMaps = _extractMaps(data);
      final list = List.of(rawMaps.map((m) => AdminFincaModel.fromJson(m))).cast<AdminFincaModel>();
      await _saveFincasCache(list);
      return list;
    } on ApiException catch (error) {
      if (error.statusCode == 0 || AppSession.isOfflineSession) {
        return _readFincasCache();
      }
      rethrow;
    }
  }

  static Future<AdminFincaModel> crearFinca(
    String nombre,
    String ubicacion,
  ) async {
    final token = _token;
    final payload = <String, dynamic>{
      'nombre': nombre,
      'ubicacion': ubicacion,
    };
    if (!AppSession.isOfflineSession) {
      try {
        final data = await ApiClient.post('/api/v1/farms', payload, token: token);
        final created = AdminFincaModel.fromJson(_asMap(data));
        final current = await _readFincasCache();
        await _saveFincasCache([created, ...current]);
        return created;
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }
    await _enqueue(endpoint: '/api/v1/farms', method: 'POST', payload: payload);
    final localItem = AdminFincaModel(
      id: -DateTime.now().millisecondsSinceEpoch,
      nombre: nombre,
      ubicacion: ubicacion,
    );
    final current = await _readFincasCache();
    await _saveFincasCache([localItem, ...current]);
    return localItem;
  }

  static Future<AdminFincaModel> editarFinca(
    int id,
    String nombre,
    String ubicacion,
  ) async {
    final token = _token;
    final payload = <String, dynamic>{
      'nombre': nombre,
      'ubicacion': ubicacion,
    };
    if (!AppSession.isOfflineSession) {
      try {
        final data =
            await ApiClient.patch('/api/v1/farms/$id', payload, token: token);
        final updated = AdminFincaModel.fromJson(_asMap(data));
        final current = await _readFincasCache();
        await _saveFincasCache(
          current.map((f) => f.id == id ? updated : f).toList(),
        );
        return updated;
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }
    await _enqueue(
      endpoint: '/api/v1/farms/$id',
      method: 'PATCH',
      payload: payload,
    );
    final updated = AdminFincaModel(id: id, nombre: nombre, ubicacion: ubicacion);
    final current = await _readFincasCache();
    await _saveFincasCache(
      current.map((f) => f.id == id ? updated : f).toList(),
    );
    return updated;
  }

  static Future<AdminFincaModel> activarFinca(int id) async {
    final token = _token;
    if (!AppSession.isOfflineSession) {
      try {
        final data = await ApiClient.post(
          '/api/v1/farms/$id/activate',
          const {},
          token: token,
        );
        return AdminFincaModel.fromJson(_asMap(data));
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }
    await _enqueue(
      endpoint: '/api/v1/farms/$id/activate',
      method: 'POST',
      payload: const {},
    );
    final cached = await _readFincasCache();
    for (final f in cached) {
      if (f.id == id) return f;
    }
    return AdminFincaModel(id: id, nombre: 'Finca #$id', ubicacion: '');
  }

  static Future<List<AdminUsuarioModel>> listarUsuarios() async {
    final token = _token;
    if (AppSession.isOfflineSession) {
      return _readUsuariosCache();
    }
    try {
      final data = await ApiClient.get('/api/v1/users', token: token);
      final list = _extractMaps(data).map((m) => AdminUsuarioModel.fromJson(m)).toList();
      final typed = List.of(list).cast<AdminUsuarioModel>();
      await _saveUsuariosCache(typed);
      return typed;
    } on ApiException catch (error) {
      if (error.statusCode == 0 || AppSession.isOfflineSession) {
        return _readUsuariosCache();
      }
      rethrow;
    }
  }

  static Future<AdminUsuarioModel> crearUsuario({
    required String nombre,
    required String correo,
    required String password,
    required String rol,
    required int fincaId,
  }) async {
    final token = _token;
    final payload = <String, dynamic>{
      'nombre': nombre,
      'email': correo,
      'password': password,
      'role': rol,
      'farm_id': fincaId,
    };
    if (!AppSession.isOfflineSession) {
      try {
        final data = await ApiClient.post('/api/v1/users', payload, token: token);
        final created = AdminUsuarioModel.fromJson(_asMap(data));
        final current = await _readUsuariosCache();
        await _saveUsuariosCache([created, ...current]);
        return created;
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }
    await _enqueue(endpoint: '/api/v1/users', method: 'POST', payload: payload);
    final localUser = AdminUsuarioModel(
      id: -DateTime.now().millisecondsSinceEpoch,
      nombre: nombre,
      correo: correo,
      fincaId: fincaId,
      rol: rol,
      activo: true,
      permisos: const [],
    );
    final current = await _readUsuariosCache();
    await _saveUsuariosCache([localUser, ...current]);
    return localUser;
  }

  static Future<AdminUsuarioModel> actualizarUsuario(
    int id, {
    String? nombre,
    String? rol,
    int? fincaId,
    bool? activo,
    List<String>? permisos,
    String? password,
  }) async {
    final token = _token;
    final payload = <String, dynamic>{
      if (nombre != null) 'nombre': nombre,
      if (rol != null) 'role': rol,
      if (fincaId != null) 'farm_id': fincaId,
      if (activo != null) 'is_active': activo,
      if (permisos != null) 'permisos': permisos,
      if (password != null) 'password': password,
    };
    if (!AppSession.isOfflineSession) {
      try {
        final data =
            await ApiClient.patch('/api/v1/users/$id', payload, token: token);
        final updated = AdminUsuarioModel.fromJson(_asMap(data));
        final current = await _readUsuariosCache();
        await _saveUsuariosCache(
          current.map((u) => u.id == id ? updated : u).toList(),
        );
        return updated;
      } on ApiException catch (error) {
        if (error.statusCode != 0) rethrow;
      }
    }
    await _enqueue(
      endpoint: '/api/v1/users/$id',
      method: 'PATCH',
      payload: payload,
    );
    final current = await _readUsuariosCache();
    AdminUsuarioModel? existing;
    for (final u in current) {
      if (u.id == id) {
        existing = u;
        break;
      }
    }
    final updated = AdminUsuarioModel(
      id: id,
      nombre: nombre ?? existing?.nombre ?? 'Usuario',
      correo: existing?.correo ?? '',
      fincaId: fincaId ?? existing?.fincaId,
      rol: rol ?? existing?.rol ?? 'TRABAJADOR',
      activo: activo ?? existing?.activo ?? true,
      permisos: permisos ?? existing?.permisos ?? const [],
    );
    await _saveUsuariosCache(
      current.map((u) => u.id == id ? updated : u).toList(),
    );
    return updated;
  }
}

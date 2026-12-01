import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/utils/date_format.dart';

/// Alarma de la finca: algo que requiere atencion.
class Alerta {
  const Alerta({
    required this.key,
    required this.tipo,
    required this.severidad,
    required this.titulo,
    required this.detalle,
    required this.modulo,
    this.fecha,
  });

  factory Alerta.fromJson(Map<String, dynamic> json) => Alerta(
    key: json['key'] as String,
    tipo: json['tipo'] as String,
    severidad: json['severidad'] as String,
    titulo: json['titulo'] as String,
    detalle: json['detalle'] as String,
    modulo: json['modulo'] as String,
    fecha: parseApiDate(json['fecha']),
  );

  Map<String, dynamic> toJson() => {
    'key': key,
    'tipo': tipo,
    'severidad': severidad,
    'titulo': titulo,
    'detalle': detalle,
    'modulo': modulo,
    'fecha': fecha?.toIso8601String(),
  };

  final String key;
  final String tipo;
  // ALTA o MEDIA.
  final String severidad;
  final String titulo;
  final String detalle;
  // sanidad, reproduccion o insumos.
  final String modulo;
  final DateTime? fecha;

  bool get esAlta => severidad == 'ALTA';
}

abstract interface class AlertsRepository {
  Future<List<Alerta>> alertas();
}

class AlertsApiService implements AlertsRepository {
  const AlertsApiService();

  String get _cacheKey {
    final farmPart = AppSession.farmId?.toString() ?? 'default';
    return 'gavac_alerts_farm_$farmPart';
  }

  Future<void> _saveCache(List<Alerta> items) async {
    try {
      final prefs = await SharedPreferences.getInstance()
          ;
      await prefs.setString(
        _cacheKey,
        jsonEncode(items.map((a) => a.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<List<Alerta>?> _readCache() async {
    try {
      final prefs = await SharedPreferences.getInstance()
          ;
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType()
          .map((e) => Alerta.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<Alerta>> alertas() async {
    final token = AppSession.accessToken;
    if (token == null || token.isEmpty) {
      final cached = await _readCache();
      if (cached != null) return cached;
      throw const ApiException(401, 'Inicia sesión para ver las alarmas.');
    }
    try {
      final data = await ApiClient.get('/api/v1/alerts', token: token);
      if (data is! List) {
        throw const FormatException('La respuesta de alarmas no es válida.');
      }
      final parsed = data
          .whereType()
          .map((e) => Alerta.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      await _saveCache(parsed);
      return parsed;
    } on ApiException catch (error) {
      if (error.statusCode == 0 || AppSession.isOfflineSession) {
        final cached = await _readCache();
        if (cached != null) return cached;
      }
      rethrow;
    }
  }
}

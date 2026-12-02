import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/session/app_session.dart';

/// Indicadores del inicio para la finca activa.
class DashboardSummary {
  const DashboardSummary({
    this.farmName,
    this.totalAnimales = 0,
    this.hembras = 0,
    this.machos = 0,
    this.pesoPromedioKg,
    this.animalesEnTratamiento = 0,
    this.vacunasPorVencer = 0,
    this.vacunasVencidas = 0,
    this.vacasGestantes = 0,
    this.partosProximos = 0,
    this.lecheLitros30Dias = 0,
    this.lechePromedioOrdeno,
    this.insumosBajoMinimo = 0,
    this.alertas = 0,
  });

  factory DashboardSummary.fromJson(
    Map<String, dynamic> json,
  ) => DashboardSummary(
    farmName: json['farm_name'] as String?,
    totalAnimales: json['total_animales'] as int? ?? 0,
    hembras: json['hembras'] as int? ?? 0,
    machos: json['machos'] as int? ?? 0,
    pesoPromedioKg: (json['peso_promedio_kg'] as num?)?.toDouble(),
    animalesEnTratamiento: json['animales_en_tratamiento'] as int? ?? 0,
    vacunasPorVencer: json['vacunas_por_vencer'] as int? ?? 0,
    vacunasVencidas: json['vacunas_vencidas'] as int? ?? 0,
    vacasGestantes: json['vacas_gestantes'] as int? ?? 0,
    partosProximos: json['partos_proximos'] as int? ?? 0,
    lecheLitros30Dias: (json['leche_litros_30_dias'] as num?)?.toDouble() ?? 0,
    lechePromedioOrdeno: (json['leche_promedio_ordeno'] as num?)?.toDouble(),
    insumosBajoMinimo: json['insumos_bajo_minimo'] as int? ?? 0,
    alertas: json['alertas'] as int? ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'farm_name': farmName,
    'total_animales': totalAnimales,
    'hembras': hembras,
    'machos': machos,
    'peso_promedio_kg': pesoPromedioKg,
    'animales_en_tratamiento': animalesEnTratamiento,
    'vacunas_por_vencer': vacunasPorVencer,
    'vacunas_vencidas': vacunasVencidas,
    'vacas_gestantes': vacasGestantes,
    'partos_proximos': partosProximos,
    'leche_litros_30_dias': lecheLitros30Dias,
    'leche_promedio_ordeno': lechePromedioOrdeno,
    'insumos_bajo_minimo': insumosBajoMinimo,
    'alertas': alertas,
  };

  final String? farmName;
  final int totalAnimales;
  final int hembras;
  final int machos;
  final double? pesoPromedioKg;
  final int animalesEnTratamiento;
  final int vacunasPorVencer;
  final int vacunasVencidas;
  final int vacasGestantes;
  // Partos esperados en los proximos 30 dias.
  final int partosProximos;
  final double lecheLitros30Dias;
  final double? lechePromedioOrdeno;
  final int insumosBajoMinimo;
  final int alertas;
}

abstract interface class DashboardRepository {
  Future<DashboardSummary> summary();
}

class DashboardApiService implements DashboardRepository {
  const DashboardApiService();

  String get _cacheKey {
    final farmPart = AppSession.farmId?.toString() ?? 'default';
    return 'gavac_dashboard_farm_$farmPart';
  }

  Future<void> _saveCache(DashboardSummary data) async {
    try {
      final prefs = await SharedPreferences.getInstance()
          ;
      await prefs.setString(_cacheKey, jsonEncode(data.toJson()));
    } catch (_) {}
  }

  Future<DashboardSummary?> _readCache() async {
    try {
      final prefs = await SharedPreferences.getInstance()
          ;
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return DashboardSummary.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<DashboardSummary> summary() async {
    final token = AppSession.accessToken;
    if (token == null || token.isEmpty) {
      final cached = await _readCache();
      if (cached != null) return cached;
      throw const ApiException(401, 'Inicia sesión para ver el resumen.');
    }
    try {
      final raw = await ApiClient.get('/api/v1/dashboard', token: token);
      final parsed = DashboardSummary.fromJson(raw as Map<String, dynamic>);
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

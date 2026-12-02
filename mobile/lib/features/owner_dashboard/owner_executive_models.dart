import 'package:material_ui/material_ui.dart';

import '../dueno/data/models/dueno_models.dart';

enum MetricTone { neutral, profit, warning, risk }

enum HorizonWindow { d30, d90, cycle }

enum CattleCategory { engorde, levante, salida, cria }

String formatCopCurrency(num pesos) {
  final isNegative = pesos < 0;
  final absRounded = pesos.abs().round();
  final digits = absRounded.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return '${isNegative ? '-' : ''}\$${buffer.toString()} COP';
}

String formatCopMillions(double millions, {int decimals = 1}) {
  return formatCopCurrency(millions * 1e6);
}

String formatHeadsCount(int heads) {
  final digits = heads.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return '${heads < 0 ? '-' : ''}${buffer.toString()} ${heads == 1 ? 'cabeza' : 'cabezas'}';
}

class OwnerExecutiveTokens {
  static const Color brandPrimary = Color(0xFF1A3A32);
  static const Color brandSecondary = Color(0xFF2D5A4C);
  static const Color bgCanvas = Color(0xFFF8FAFC);
  static const Color bgSurface = Color(0xFFFFFFFF);
  static const Color bgElevated = Color(0xFFF1F5F9);
  static const Color borderSubtle = Color(0xFFE2E8F0);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color profit = Color(0xFF15803D);
  static const Color warning = Color(0xFFB45309);
  static const Color risk = Color(0xFFB91C1C);
  static const Color info = Color(0xFF1D4ED8);

  static Color toneColor(MetricTone tone) {
    switch (tone) {
      case MetricTone.profit:
        return profit;
      case MetricTone.warning:
        return warning;
      case MetricTone.risk:
        return risk;
      case MetricTone.neutral:
        return textSecondary;
    }
  }
}

class ExecutiveKpiItem {
  final String label;
  final String value;
  final String delta;
  final MetricTone tone;

  const ExecutiveKpiItem({
    required this.label,
    required this.value,
    required this.delta,
    required this.tone,
  });
}

class MarketPriceQuote {
  final int standingPricePerKg;
  final int carcassPricePerKg;
  final double dailyChangePercent;
  final String marketSource;
  final String updatedAtLabel;

  const MarketPriceQuote({
    required this.standingPricePerKg,
    required this.carcassPricePerKg,
    required this.dailyChangePercent,
    required this.marketSource,
    required this.updatedAtLabel,
  });

  MarketPriceQuote copyWith({
    int? standingPricePerKg,
    int? carcassPricePerKg,
    double? dailyChangePercent,
    String? marketSource,
    String? updatedAtLabel,
  }) {
    return MarketPriceQuote(
      standingPricePerKg: standingPricePerKg ?? this.standingPricePerKg,
      carcassPricePerKg: carcassPricePerKg ?? this.carcassPricePerKg,
      dailyChangePercent: dailyChangePercent ?? this.dailyChangePercent,
      marketSource: marketSource ?? this.marketSource,
      updatedAtLabel: updatedAtLabel ?? this.updatedAtLabel,
    );
  }
}

class LotEfficiencyRow {
  final String id;
  final String farmName;
  final String lotName;
  final CattleCategory category;
  final int heads;
  final double avgWeightKg;
  final double targetWeightKg;
  final int ckgPerKg;
  final MetricTone tone;

  const LotEfficiencyRow({
    required this.id,
    required this.farmName,
    required this.lotName,
    required this.category,
    required this.heads,
    required this.avgWeightKg,
    required this.targetWeightKg,
    required this.ckgPerKg,
    required this.tone,
  });

  String get categoryLabel {
    switch (category) {
      case CattleCategory.engorde:
        return 'Engorde';
      case CattleCategory.levante:
        return 'Levante';
      case CattleCategory.salida:
        return 'Salida';
      case CattleCategory.cria:
        return 'Cría';
    }
  }

  int marginPerKg(int refPricePerKg) => refPricePerKg - ckgPerKg;

  double estimatedValueMillions(int refPricePerKg) {
    return (heads * avgWeightKg * refPricePerKg) / 1e6;
  }

  double sensitivityMillions(int priceDeltaPerKg) {
    return (heads * avgWeightKg * priceDeltaPerKg) / 1e6;
  }

  LotEfficiencyRow copyWith({
    String? farmName,
    String? lotName,
    CattleCategory? category,
    int? heads,
    double? avgWeightKg,
    double? targetWeightKg,
    int? ckgPerKg,
    MetricTone? tone,
  }) {
    return LotEfficiencyRow(
      id: id,
      farmName: farmName ?? this.farmName,
      lotName: lotName ?? this.lotName,
      category: category ?? this.category,
      heads: heads ?? this.heads,
      avgWeightKg: avgWeightKg ?? this.avgWeightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      ckgPerKg: ckgPerKg ?? this.ckgPerKg,
      tone: tone ?? this.tone,
    );
  }
}

class FarmVariableState {
  final String id;
  final String name;
  final String region;
  final int heads;
  final double avgWeightKg;
  final double dailyCostMillions;
  final double periodGainMillions;
  final double periodLossMillions;
  final int ckgPerKg;
  final Color accentColor;

  const FarmVariableState({
    required this.id,
    required this.name,
    required this.region,
    required this.heads,
    required this.avgWeightKg,
    required this.dailyCostMillions,
    required this.periodGainMillions,
    required this.periodLossMillions,
    required this.ckgPerKg,
    required this.accentColor,
  });

  double standingValueMillions(int refPricePerKg) {
    return (heads * avgWeightKg * refPricePerKg) / 1e6;
  }

  double get avgValuePerHeadMillions {
    if (heads <= 0) return 0;
    return periodGainMillions / heads;
  }

  FarmVariableState copyWith({
    String? id,
    String? name,
    String? region,
    int? heads,
    double? avgWeightKg,
    double? dailyCostMillions,
    double? periodGainMillions,
    double? periodLossMillions,
    int? ckgPerKg,
    Color? accentColor,
  }) {
    return FarmVariableState(
      id: id ?? this.id,
      name: name ?? this.name,
      region: region ?? this.region,
      heads: heads ?? this.heads,
      avgWeightKg: avgWeightKg ?? this.avgWeightKg,
      dailyCostMillions: dailyCostMillions ?? this.dailyCostMillions,
      periodGainMillions: periodGainMillions ?? this.periodGainMillions,
      periodLossMillions: periodLossMillions ?? this.periodLossMillions,
      ckgPerKg: ckgPerKg ?? this.ckgPerKg,
      accentColor: accentColor ?? this.accentColor,
    );
  }
}

class FinancialAlertItem {
  final String title;
  final String detail;
  final String badge;
  final MetricTone tone;

  const FinancialAlertItem({
    required this.title,
    required this.detail,
    required this.badge,
    required this.tone,
  });
}

class OwnerDashboardSnapshot {
  final String scopeLabel;
  final MarketPriceQuote marketQuote;
  final String syncLabel;
  final List<FarmVariableState> farms;
  final List<LotEfficiencyRow> lots;
  final List<FinancialAlertItem> alerts;

  const OwnerDashboardSnapshot({
    required this.scopeLabel,
    required this.marketQuote,
    required this.syncLabel,
    required this.farms,
    required this.lots,
    required this.alerts,
  });

  int get refPricePerKg => marketQuote.standingPricePerKg;

  int get totalHeads => farms.fold(0, (sum, f) => sum + f.heads);

  double get totalStandingWeightKg =>
      farms.fold(0, (sum, f) => sum + (f.heads * f.avgWeightKg));

  double get totalStandingValueMillions =>
      farms.fold(0, (sum, f) => sum + f.standingValueMillions(refPricePerKg));

  double get totalDailyCostMillions =>
      farms.fold(0, (sum, f) => sum + f.dailyCostMillions);

  double get totalGainMillions =>
      farms.fold(0, (sum, f) => sum + f.periodGainMillions);

  double get totalLossMillions =>
      farms.fold(0, (sum, f) => sum + f.periodLossMillions);

  double get avgHeadsPerFarm {
    if (farms.isEmpty) return 0;
    return totalHeads / farms.length;
  }

  double get avgGainPerHeadMillions {
    if (totalHeads <= 0) return 0;
    return totalGainMillions / totalHeads;
  }

  FarmVariableState? get highestCattleFarm {
    if (farms.isEmpty) return null;
    return farms.reduce((a, b) => a.heads >= b.heads ? a : b);
  }

  FarmVariableState? get lowestCattleFarm {
    if (farms.isEmpty) return null;
    return farms.reduce((a, b) => a.heads <= b.heads ? a : b);
  }

  int get weightedCkgPerKg {
    final totalKg = farms.fold<double>(
      0,
      (sum, f) => sum + (f.heads * f.avgWeightKg),
    );
    if (totalKg == 0) return 0;
    final weightedCost = farms.fold<double>(
      0,
      (sum, f) => sum + (f.heads * f.avgWeightKg * f.ckgPerKg),
    );
    return (weightedCost / totalKg).round();
  }

  int get weightedMarginPerKg => refPricePerKg - weightedCkgPerKg;

  List<ExecutiveKpiItem> kpisFor(
    HorizonWindow horizon, {
    String? selectedFarmName,
  }) {
    final factor = switch (horizon) {
      HorizonWindow.d30 => 0.35,
      HorizonWindow.d90 => 1.0,
      HorizonWindow.cycle => 1.65,
    };
    final horizonTag = switch (horizon) {
      HorizonWindow.d30 => '30 DÍAS',
      HorizonWindow.d90 => '90 DÍAS',
      HorizonWindow.cycle => 'CICLO',
    };

    final scopedFarms = selectedFarmName == null
        ? farms
        : farms.where((f) => f.name == selectedFarmName).toList();
    final activeFarms = scopedFarms.isEmpty ? farms : scopedFarms;

    final scopedHeads = activeFarms.fold(0, (sum, f) => sum + f.heads);
    final scopedDailyCost = activeFarms.fold<double>(
      0,
      (sum, f) => sum + f.dailyCostMillions,
    );
    final scopedGain =
        activeFarms.fold<double>(0, (sum, f) => sum + f.periodGainMillions) *
        factor;
    final scopedLoss =
        activeFarms.fold<double>(0, (sum, f) => sum + f.periodLossMillions) *
        factor;
    final netEstimate = scopedGain - scopedLoss;
    final avgPerHeadMillions = scopedHeads > 0 ? (scopedGain / scopedHeads) : 0.0;

    return [
      ExecutiveKpiItem(
        label: 'GANANCIA DEL PERIODO ($horizonTag)',
        value: formatCopMillions(scopedGain),
        delta: 'Promedio por animal: ${formatCopMillions(avgPerHeadMillions)}',
        tone: MetricTone.profit,
      ),
      ExecutiveKpiItem(
        label: 'GASTO DIARIO DE LA FINCA',
        value: '${formatCopMillions(scopedDailyCost)}/día',
        delta: 'En ${activeFarms.length} finca(s) · ${formatHeadsCount(scopedHeads)}',
        tone: MetricTone.warning,
      ),
      ExecutiveKpiItem(
        label: 'GASTOS DEL PERIODO ($horizonTag)',
        value: formatCopMillions(scopedLoss),
        delta: 'Balance del periodo: ${formatCopMillions(netEstimate)}',
        tone: netEstimate >= 0 ? MetricTone.profit : MetricTone.risk,
      ),
      ExecutiveKpiItem(
        label: 'PROMEDIO DE ANIMALES POR FINCA',
        value: formatHeadsCount((scopedHeads / activeFarms.length).round()),
        delta: 'Total activo: ${formatHeadsCount(scopedHeads)}',
        tone: MetricTone.neutral,
      ),
    ];
  }

  OwnerDashboardSnapshot alignWithBackendFincas(
    List<FincaDuenoModel> backendFincas,
  ) {
    if (backendFincas.isEmpty) return this;

    final updatedFarms = <FarmVariableState>[];
    for (var i = 0; i < backendFincas.length; i++) {
      final bf = backendFincas[i];
      if (i < farms.length) {
        updatedFarms.add(
          farms[i].copyWith(
            id: '${bf.id}',
            name: bf.name,
            region: bf.location,
          ),
        );
      } else {
        final base = farms[i % farms.length];
        updatedFarms.add(
          FarmVariableState(
            id: '${bf.id}',
            name: bf.name,
            region: bf.location,
            heads: (base.heads * 0.7).round().clamp(120, 3000),
            avgWeightKg: base.avgWeightKg,
            dailyCostMillions: double.parse(
              (base.dailyCostMillions * 0.75).toStringAsFixed(2),
            ),
            periodGainMillions: double.parse(
              (base.periodGainMillions * 0.75).toStringAsFixed(1),
            ),
            periodLossMillions: double.parse(
              (base.periodLossMillions * 0.75).toStringAsFixed(1),
            ),
            ckgPerKg: base.ckgPerKg,
            accentColor: base.accentColor,
          ),
        );
      }
    }

    final firstFarmName = updatedFarms.first.name;
    final totalCount = updatedFarms.fold(0, (s, f) => s + f.heads);
    final updatedLots = lots.asMap().entries.map((entry) {
      final idx = entry.key;
      final lot = entry.value;
      final targetFarm = updatedFarms[idx % updatedFarms.length];
      return lot.copyWith(farmName: targetFarm.name);
    }).toList();

    return OwnerDashboardSnapshot(
      scopeLabel:
          '${updatedFarms.length} Fincas · ${formatHeadsCount(totalCount)} ($firstFarmName y red)',
      marketQuote: marketQuote,
      syncLabel: syncLabel,
      farms: updatedFarms,
      lots: updatedLots,
      alerts: alerts,
    );
  }

  OwnerDashboardSnapshot updateMarketPrices({
    required int standingPricePerKg,
    required int carcassPricePerKg,
    required String updatedAtLabel,
  }) {
    final deltaPct = refPricePerKg > 0
        ? (((standingPricePerKg - refPricePerKg) / refPricePerKg) * 1000).round() /
              10
        : 0.0;
    return OwnerDashboardSnapshot(
      scopeLabel: scopeLabel,
      marketQuote: marketQuote.copyWith(
        standingPricePerKg: standingPricePerKg,
        carcassPricePerKg: carcassPricePerKg,
        dailyChangePercent: deltaPct,
        updatedAtLabel: updatedAtLabel,
      ),
      syncLabel: 'Mercado actualizado $updatedAtLabel',
      farms: farms,
      lots: lots,
      alerts: alerts,
    );
  }

  OwnerDashboardSnapshot simulateSale({
    required String farmId,
    required int headsSold,
    required int pricePerKg,
  }) {
    final idx = farms.indexWhere((f) => f.id == farmId);
    if (idx == -1 || headsSold <= 0) return this;
    final target = farms[idx];
    final actualSold = headsSold.clamp(1, target.heads);
    final saleValueMillions =
        (actualSold * target.avgWeightKg * pricePerKg) / 1e6;
    final costReliefMillions =
        (actualSold * target.avgWeightKg * target.ckgPerKg) / 1e6;
    final netGainMillions = (saleValueMillions - costReliefMillions).clamp(
      0.5,
      saleValueMillions,
    );
    final dailyCostReduction = target.heads > 0
        ? (target.dailyCostMillions * (actualSold / target.heads))
        : 0.0;

    final updatedFarms = List<FarmVariableState>.from(farms);
    updatedFarms[idx] = target.copyWith(
      heads: target.heads - actualSold,
      dailyCostMillions: double.parse(
        (target.dailyCostMillions - dailyCostReduction)
            .clamp(0.1, 999)
            .toStringAsFixed(2),
      ),
      periodGainMillions: double.parse(
        (target.periodGainMillions + netGainMillions).toStringAsFixed(1),
      ),
    );

    final totalCount = updatedFarms.fold(0, (s, f) => s + f.heads);
    final newAlert = FinancialAlertItem(
      title: 'Venta simulada · ${target.name}',
      detail:
          'Salida de ${formatHeadsCount(actualSold)} a ${formatCopCurrency(pricePerKg)}/kg (+${formatCopMillions(netGainMillions)}).',
      badge: '-${formatCopMillions(saleValueMillions)}',
      tone: MetricTone.profit,
    );

    return OwnerDashboardSnapshot(
      scopeLabel: '${updatedFarms.length} Fincas · ${formatHeadsCount(totalCount)}',
      marketQuote: marketQuote,
      syncLabel: 'Simulación: Venta de ${formatHeadsCount(actualSold)} en ${target.name}',
      farms: updatedFarms,
      lots: lots,
      alerts: [newAlert, ...alerts.take(3)],
    );
  }

  OwnerDashboardSnapshot simulateCattleTransfer({
    required String fromFarmId,
    required String toFarmId,
    required int headsMoved,
  }) {
    if (fromFarmId == toFarmId || headsMoved <= 0) return this;
    final fromIdx = farms.indexWhere((f) => f.id == fromFarmId);
    final toIdx = farms.indexWhere((f) => f.id == toFarmId);
    if (fromIdx == -1 || toIdx == -1) return this;

    final origin = farms[fromIdx];
    final destination = farms[toIdx];
    final moved = headsMoved.clamp(1, origin.heads);
    final dailyShift = origin.heads > 0
        ? (origin.dailyCostMillions * (moved / origin.heads))
        : 0.0;

    final updatedFarms = List<FarmVariableState>.from(farms);
    updatedFarms[fromIdx] = origin.copyWith(
      heads: origin.heads - moved,
      dailyCostMillions: double.parse(
        (origin.dailyCostMillions - dailyShift)
            .clamp(0.1, 999)
            .toStringAsFixed(2),
      ),
    );
    updatedFarms[toIdx] = destination.copyWith(
      heads: destination.heads + moved,
      dailyCostMillions: double.parse(
        (destination.dailyCostMillions + dailyShift).toStringAsFixed(2),
      ),
    );

    final totalCount = updatedFarms.fold(0, (s, f) => s + f.heads);
    final newAlert = FinancialAlertItem(
      title: 'Movimiento de ganado · ${origin.name} → ${destination.name}',
      detail:
          'Traslado de ${formatHeadsCount(moved)} y costo diario asociado de ${formatCopMillions(dailyShift)}/día.',
      badge: formatHeadsCount(moved),
      tone: MetricTone.warning,
    );

    return OwnerDashboardSnapshot(
      scopeLabel: '${updatedFarms.length} Fincas · ${formatHeadsCount(totalCount)}',
      marketQuote: marketQuote,
      syncLabel: 'Simulación: Traslado de ${formatHeadsCount(moved)} a ${destination.name}',
      farms: updatedFarms,
      lots: lots,
      alerts: [newAlert, ...alerts.take(3)],
    );
  }

  OwnerDashboardSnapshot simulateCreateLot({
    required String farmId,
    required String lotName,
    required CattleCategory category,
    required int heads,
    required double avgWeightKg,
    required int ckgPerKg,
  }) {
    final farmIdx = farms.indexWhere((f) => f.id == farmId);
    if (farmIdx == -1 || heads <= 0 || lotName.trim().isEmpty) return this;

    final targetFarm = farms[farmIdx];
    final addedDailyCost = (heads * avgWeightKg * ckgPerKg) / 1e6 / 30;
    final tone = ckgPerKg <= refPricePerKg - 1600
        ? MetricTone.profit
        : (ckgPerKg <= refPricePerKg - 900
              ? MetricTone.warning
              : MetricTone.risk);

    final newLot = LotEfficiencyRow(
      id: 'lot_${DateTime.now().millisecondsSinceEpoch}',
      farmName: targetFarm.name,
      lotName: lotName.trim(),
      category: category,
      heads: heads,
      avgWeightKg: avgWeightKg,
      targetWeightKg: (avgWeightKg + 65).roundToDouble(),
      ckgPerKg: ckgPerKg,
      tone: tone,
    );

    final updatedFarms = List<FarmVariableState>.from(farms);
    updatedFarms[farmIdx] = targetFarm.copyWith(
      heads: targetFarm.heads + heads,
      dailyCostMillions: double.parse(
        (targetFarm.dailyCostMillions + addedDailyCost).toStringAsFixed(2),
      ),
    );

    final totalCount = updatedFarms.fold(0, (s, f) => s + f.heads);
    final newAlert = FinancialAlertItem(
      title: 'Nuevo lote · ${newLot.lotName} (${targetFarm.name})',
      detail:
          '${formatHeadsCount(heads)} · Peso promedio ${avgWeightKg.toStringAsFixed(0)} kg · Costo por kilo ${formatCopCurrency(ckgPerKg)}.',
      badge: '+${formatHeadsCount(heads)}',
      tone: tone,
    );

    return OwnerDashboardSnapshot(
      scopeLabel: '${updatedFarms.length} Fincas · ${formatHeadsCount(totalCount)}',
      marketQuote: marketQuote,
      syncLabel: 'Simulación: Lote ${newLot.lotName} creado',
      farms: updatedFarms,
      lots: [newLot, ...lots],
      alerts: [newAlert, ...alerts.take(3)],
    );
  }

  static const OwnerExecutiveConstants initialConstants =
      OwnerExecutiveConstants();
}

class OwnerExecutiveConstants {
  const OwnerExecutiveConstants();

  OwnerDashboardSnapshot buildInitialSnapshot() {
    const quote = MarketPriceQuote(
      standingPricePerKg: 8450,
      carcassPricePerKg: 16900,
      dailyChangePercent: 1.4,
      marketSource: 'Referencia Ganadera Colombia (COP)',
      updatedAtLabel: 'Hoy · 08:00',
    );

    const initialFarms = [
      FarmVariableState(
        id: 'f1',
        name: 'Hacienda La Primavera',
        region: 'Córdoba · Ceba',
        heads: 1420,
        avgWeightKg: 410,
        dailyCostMillions: 6.45,
        periodGainMillions: 1840.0,
        periodLossMillions: 42.5,
        ckgPerKg: 6150,
        accentColor: Color(0xFF1A3A32),
      ),
      FarmVariableState(
        id: 'f2',
        name: 'Finca El Paraíso',
        region: 'Antioquia · Levante',
        heads: 980,
        avgWeightKg: 285,
        dailyCostMillions: 4.10,
        periodGainMillions: 1120.0,
        periodLossMillions: 28.0,
        ckgPerKg: 6620,
        accentColor: Color(0xFF2D5A4C),
      ),
      FarmVariableState(
        id: 'f3',
        name: 'Hato San Marcos',
        region: 'Sucre · Salida',
        heads: 640,
        avgWeightKg: 468,
        dailyCostMillions: 3.25,
        periodGainMillions: 960.0,
        periodLossMillions: 15.2,
        ckgPerKg: 5890,
        accentColor: Color(0xFF1D4ED8),
      ),
      FarmVariableState(
        id: 'f4',
        name: 'Finca Santa Elena',
        region: 'Cesar · Cría y Levante',
        heads: 410,
        avgWeightKg: 245,
        dailyCostMillions: 2.15,
        periodGainMillions: 540.0,
        periodLossMillions: 19.4,
        ckgPerKg: 6980,
        accentColor: Color(0xFFB45309),
      ),
    ];

    const initialLots = [
      LotEfficiencyRow(
        id: 'l1',
        farmName: 'Hacienda La Primavera',
        lotName: 'Ceba Norte A1',
        category: CattleCategory.engorde,
        heads: 820,
        avgWeightKg: 422,
        targetWeightKg: 465,
        ckgPerKg: 6050,
        tone: MetricTone.profit,
      ),
      LotEfficiencyRow(
        id: 'l2',
        farmName: 'Finca El Paraíso',
        lotName: 'Levante Alto L2',
        category: CattleCategory.levante,
        heads: 610,
        avgWeightKg: 290,
        targetWeightKg: 360,
        ckgPerKg: 6620,
        tone: MetricTone.warning,
      ),
      LotEfficiencyRow(
        id: 'l3',
        farmName: 'Hato San Marcos',
        lotName: 'Salida Comercial C1',
        category: CattleCategory.salida,
        heads: 460,
        avgWeightKg: 472,
        targetWeightKg: 480,
        ckgPerKg: 5890,
        tone: MetricTone.profit,
      ),
      LotEfficiencyRow(
        id: 'l4',
        farmName: 'Finca Santa Elena',
        lotName: 'Maternidad y Cría M1',
        category: CattleCategory.cria,
        heads: 310,
        avgWeightKg: 240,
        targetWeightKg: 310,
        ckgPerKg: 6980,
        tone: MetricTone.risk,
      ),
    ];

    final initialAlerts = [
      FinancialAlertItem(
        title: 'Mayor inventario · Hacienda La Primavera',
        detail:
            '1.420 cabezas activas y costo diario estimado de ${formatCopCurrency(6450000)}/día.',
        badge: 'Mayor inventario',
        tone: MetricTone.profit,
      ),
      FinancialAlertItem(
        title: 'Menor inventario · Finca Santa Elena',
        detail:
            '410 cabezas activas; ganancia ajustada por costo de ${formatCopCurrency(6980)} por kilo.',
        badge: 'Menor inventario',
        tone: MetricTone.warning,
      ),
      FinancialAlertItem(
        title: 'Referencia de carne al día · Pie ${formatCopCurrency(8450)}/kg',
        detail:
            'Canal de referencia en ${formatCopCurrency(16900)}/kg con variación diaria de +1,4%.',
        badge: '+1,4% Día',
        tone: MetricTone.profit,
      ),
    ];

    final totalCount = initialFarms.fold(0, (s, f) => s + f.heads);

    return OwnerDashboardSnapshot(
      scopeLabel: '${initialFarms.length} Fincas · ${formatHeadsCount(totalCount)}',
      marketQuote: quote,
      syncLabel: 'Valores de referencia activos · Hoy 08:00',
      farms: initialFarms,
      lots: initialLots,
      alerts: initialAlerts,
    );
  }
}


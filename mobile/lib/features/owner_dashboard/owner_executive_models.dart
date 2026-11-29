import 'package:material_ui/material_ui.dart';

enum MetricTone { neutral, profit, warning, risk }

enum HorizonWindow { d30, d90, cycle }

class OwnerExecutiveTokens {
  static const Color bgCanvas = Color(0xFF0B0E11);
  static const Color bgSurface = Color(0xFF12161C);
  static const Color bgElevated = Color(0xFF181E27);
  static const Color borderSubtle = Color(0xFF1F2630);
  static const Color textPrimary = Color(0xFFF3F6FA);
  static const Color textSecondary = Color(0xFF8B95A5);
  static const Color profit = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color risk = Color(0xFFEF4444);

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

class LotEfficiencyRow {
  final String lotName;
  final String category;
  final int heads;
  final double avgWeightKg;
  final double targetWeightKg;
  final int ckgPerKg;
  final int marginPerKg;
  final MetricTone tone;

  const LotEfficiencyRow({
    required this.lotName,
    required this.category,
    required this.heads,
    required this.avgWeightKg,
    required this.targetWeightKg,
    required this.ckgPerKg,
    required this.marginPerKg,
    required this.tone,
  });

  double estimatedValueMillions(int refPricePerKg) {
    return (heads * avgWeightKg * refPricePerKg) / 1e6;
  }

  double sensitivityMillions(int priceDeltaPerKg) {
    return (heads * avgWeightKg * priceDeltaPerKg) / 1e6;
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
  final int refPricePerKg;
  final String syncLabel;
  final List<LotEfficiencyRow> lots;
  final List<FinancialAlertItem> alerts;

  const OwnerDashboardSnapshot({
    required this.scopeLabel,
    required this.refPricePerKg,
    required this.syncLabel,
    required this.lots,
    required this.alerts,
  });

  int get totalHeads => lots.fold(0, (sum, l) => sum + l.heads);

  double get totalStandingValueMillions =>
      lots.fold(0, (sum, l) => sum + l.estimatedValueMillions(refPricePerKg));

  int get weightedCkgPerKg {
    final totalKg = lots.fold<double>(
      0,
      (sum, l) => sum + (l.heads * l.avgWeightKg),
    );
    if (totalKg == 0) return 0;
    final weightedCost = lots.fold<double>(
      0,
      (sum, l) => sum + (l.heads * l.avgWeightKg * l.ckgPerKg),
    );
    return (weightedCost / totalKg).round();
  }

  int get weightedMarginPerKg => refPricePerKg - weightedCkgPerKg;

  List<ExecutiveKpiItem> kpisFor(HorizonWindow horizon) {
    final factor = switch (horizon) {
      HorizonWindow.d30 => 0.35,
      HorizonWindow.d90 => 1.0,
      HorizonWindow.cycle => 1.65,
    };
    final horizonTag = switch (horizon) {
      HorizonWindow.d30 => '30D',
      HorizonWindow.d90 => '90D',
      HorizonWindow.cycle => 'CICLO',
    };
    final ebitdaMillions = (4810 * factor).round();
    final freeCashMillions = (2190 * factor).round();

    return [
      ExecutiveKpiItem(
        label: 'PATRIMONIO EN PIE',
        value: '\$${totalStandingValueMillions.toStringAsFixed(0)} M',
        delta: '$totalHeads hd · +4,8% vs ant.',
        tone: MetricTone.profit,
      ),
      ExecutiveKpiItem(
        label: 'EBITDA EST. ($horizonTag)',
        value: '\$$ebitdaMillions M',
        delta: 'Margen neto 14,4%',
        tone: MetricTone.profit,
      ),
      ExecutiveKpiItem(
        label: 'FLUJO CAJA LIBRE ($horizonTag)',
        value: '+\$$freeCashMillions M',
        delta: '1.350 hd en ventana',
        tone: MetricTone.warning,
      ),
      ExecutiveKpiItem(
        label: 'CKG PROM. / MARGEN',
        value: '\$$weightedCkgPerKg/kg',
        delta: 'Margen +\$${weightedMarginPerKg.abs()}/kg',
        tone: weightedMarginPerKg >= 1200 ? MetricTone.profit : MetricTone.risk,
      ),
    ];
  }

  static const sample10k = OwnerDashboardSnapshot(
    scopeLabel: 'Complejo Consolidado (4 Fincas) · 10.200 HD',
    refPricePerKg: 8200,
    syncLabel: 'Consolidado hace 4m',
    lots: [
      LotEfficiencyRow(
        lotName: 'Ceba Norte A1',
        category: 'Engorde',
        heads: 1850,
        avgWeightKg: 412,
        targetWeightKg: 460,
        ckgPerKg: 6020,
        marginPerKg: 2180,
        tone: MetricTone.profit,
      ),
      LotEfficiencyRow(
        lotName: 'Ceba Sur B3',
        category: 'Engorde',
        heads: 1450,
        avgWeightKg: 386,
        targetWeightKg: 460,
        ckgPerKg: 6490,
        marginPerKg: 1710,
        tone: MetricTone.warning,
      ),
      LotEfficiencyRow(
        lotName: 'Levante Alto L2',
        category: 'Levante',
        heads: 1700,
        avgWeightKg: 268,
        targetWeightKg: 350,
        ckgPerKg: 7240,
        marginPerKg: 960,
        tone: MetricTone.risk,
      ),
      LotEfficiencyRow(
        lotName: 'Salida Export C1',
        category: 'Salida',
        heads: 500,
        avgWeightKg: 476,
        targetWeightKg: 480,
        ckgPerKg: 5790,
        marginPerKg: 2410,
        tone: MetricTone.profit,
      ),
    ],
    alerts: [
      FinancialAlertItem(
        title: 'Sobrecosto suplementacion · Levante Alto L2',
        detail: 'CKG subio +11,4% por ajuste de nucleo mineral.',
        badge: 'CKG \$7.240/kg',
        tone: MetricTone.risk,
      ),
      FinancialAlertItem(
        title: 'Ventana optima de venta · Salida Export C1',
        detail: '500 cabezas alcanzan peso objetivo en 14 dias.',
        badge: '+\$1.205 M est.',
        tone: MetricTone.profit,
      ),
      FinancialAlertItem(
        title: 'Desviacion GDP · Ceba Sur B3',
        detail: 'Ganancia diaria en 0,66 kg/d frente a meta 0,78 kg/d.',
        badge: '-15,3% GDP',
        tone: MetricTone.warning,
      ),
    ],
  );
}


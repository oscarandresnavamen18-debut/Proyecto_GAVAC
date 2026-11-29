import 'package:material_ui/material_ui.dart';

import 'owner_executive_models.dart';

class OwnerCommandCenterPage extends StatefulWidget {
  final OwnerDashboardSnapshot snapshot;

  const OwnerCommandCenterPage({
    super.key,
    this.snapshot = OwnerDashboardSnapshot.sample10k,
  });

  @override
  State<OwnerCommandCenterPage> createState() => _OwnerCommandCenterPageState();
}

class _OwnerCommandCenterPageState extends State<OwnerCommandCenterPage> {
  HorizonWindow _horizon = HorizonWindow.d90;
  LotEfficiencyRow? _selectedLot;

  TextStyle _monoStyle({
    required double size,
    FontWeight weight = FontWeight.w600,
    Color color = OwnerExecutiveTokens.textPrimary,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.snapshot;
    final kpis = data.kpisFor(_horizon);

    return Container(
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgCanvas,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 1024;
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(data),
                const SizedBox(height: 16),
                _buildKpiGrid(kpis, isWide),
                const SizedBox(height: 16),
                isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 7,
                            child: _buildLotsCard(
                              data.lots,
                              data.refPricePerKg,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 5,
                            child: _buildAlertsCard(data.alerts),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          _buildLotsCard(data.lots, data.refPricePerKg),
                          const SizedBox(height: 16),
                          _buildAlertsCard(data.alerts),
                        ],
                      ),
                if (_selectedLot != null) ...[
                  const SizedBox(height: 16),
                  _buildLotDetailPanel(_selectedLot!, data.refPricePerKg),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopBar(OwnerDashboardSnapshot data) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 10,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'OWNER DESK',
                style: _monoStyle(
                  size: 12,
                  weight: FontWeight.w700,
                  color: OwnerExecutiveTokens.profit,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                data.scopeLabel,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: OwnerExecutiveTokens.textPrimary,
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _horizonChip(HorizonWindow.d30, '30D'),
              _horizonChip(HorizonWindow.d90, '90D'),
              _horizonChip(HorizonWindow.cycle, 'CICLO'),
              const SizedBox(width: 8),
              Text(
                'Ref. Pie: \$${data.refPricePerKg}/kg',
                style: _monoStyle(
                  size: 13,
                  weight: FontWeight.w600,
                  color: OwnerExecutiveTokens.profit,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                data.syncLabel,
                style: const TextStyle(
                  fontSize: 12,
                  color: OwnerExecutiveTokens.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _horizonChip(HorizonWindow window, String label) {
    final active = _horizon == window;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () => setState(() => _horizon = window),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? OwnerExecutiveTokens.profit.withValues(alpha: 0.16)
              : OwnerExecutiveTokens.bgElevated,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active
                ? OwnerExecutiveTokens.profit
                : OwnerExecutiveTokens.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: _monoStyle(
            size: 11,
            color: active
                ? OwnerExecutiveTokens.profit
                : OwnerExecutiveTokens.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildKpiGrid(List<ExecutiveKpiItem> kpis, bool isWide) {
    if (isWide) {
      return Row(
        children: kpis
            .map(
              (item) => Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: item == kpis.last ? 0 : 16),
                  child: _buildKpiCard(item),
                ),
              ),
            )
            .toList(),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: kpis.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.75,
      ),
      itemBuilder: (_, index) => _buildKpiCard(kpis[index]),
    );
  }

  Widget _buildKpiCard(ExecutiveKpiItem item) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: OwnerExecutiveTokens.textSecondary,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.value,
            style: _monoStyle(size: 24, weight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            item.delta,
            style: _monoStyle(
              size: 12,
              weight: FontWeight.w500,
              color: OwnerExecutiveTokens.toneColor(item.tone),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLotsCard(List<LotEfficiencyRow> lots, int refPricePerKg) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Eficiencia y Margen por Lote Macro',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: OwnerExecutiveTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ...lots.map((lot) {
            final isSelected = _selectedLot?.lotName == lot.lotName;
            final color = OwnerExecutiveTokens.toneColor(lot.tone);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _selectedLot = lot),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: OwnerExecutiveTokens.bgElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected
                          ? color
                          : OwnerExecutiveTokens.borderSubtle,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${lot.lotName} · ${lot.heads} hd · ${lot.avgWeightKg.toStringAsFixed(0)} kg',
                          style: _monoStyle(size: 12, weight: FontWeight.w500),
                        ),
                      ),
                      Text(
                        'CKG \$${lot.ckgPerKg} | +\$${lot.marginPerKg}/kg',
                        style: _monoStyle(
                          size: 12,
                          weight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAlertsCard(List<FinancialAlertItem> alerts) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Radar de Desviaciones',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: OwnerExecutiveTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ...alerts.map((alert) {
            final color = OwnerExecutiveTokens.toneColor(alert.tone);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: OwnerExecutiveTokens.bgElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withValues(alpha: 0.7)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          alert.title,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        alert.badge,
                        style: _monoStyle(size: 11, color: color),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    alert.detail,
                    style: const TextStyle(
                      fontSize: 11,
                      color: OwnerExecutiveTokens.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildLotDetailPanel(LotEfficiencyRow lot, int refPricePerKg) {
    final valueM = lot.estimatedValueMillions(refPricePerKg);
    final plus300M = lot.sensitivityMillions(300);
    final minus300M = lot.sensitivityMillions(-300);
    final tone = OwnerExecutiveTokens.toneColor(lot.tone);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tone),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${lot.lotName} (${lot.category}) · Meta ${lot.targetWeightKg.toStringAsFixed(0)} kg',
                style: _monoStyle(size: 13, weight: FontWeight.w700),
              ),
              TextButton(
                onPressed: () => setState(() => _selectedLot = null),
                child: const Text('Cerrar'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 20,
            runSpacing: 6,
            children: [
              Text(
                'Valor en pie est.: \$${valueM.toStringAsFixed(1)} M',
                style: _monoStyle(size: 12, color: OwnerExecutiveTokens.profit),
              ),
              Text(
                'Sensibilidad +\$300/kg: +\$${plus300M.toStringAsFixed(1)} M',
                style: _monoStyle(
                  size: 12,
                  color: OwnerExecutiveTokens.textPrimary,
                ),
              ),
              Text(
                'Sensibilidad -\$300/kg: \$${minus300M.toStringAsFixed(1)} M',
                style: _monoStyle(
                  size: 12,
                  color: OwnerExecutiveTokens.warning,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


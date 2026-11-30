import 'dart:math' as math;

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../dueno/data/models/dueno_models.dart';
import 'owner_executive_models.dart';

class OwnerCommandCenterPage extends StatefulWidget {
  final List<FincaDuenoModel> backendFincas;

  const OwnerCommandCenterPage({
    super.key,
    this.backendFincas = const [],
  });

  @override
  State<OwnerCommandCenterPage> createState() => _OwnerCommandCenterPageState();
}

class _OwnerCommandCenterPageState extends State<OwnerCommandCenterPage> {
  HorizonWindow _horizon = HorizonWindow.d90;
  String? _selectedFarmName;
  LotEfficiencyRow? _selectedLot;
  late OwnerDashboardSnapshot _snapshot;

  String? _saleFarmId;
  int _saleHeads = 35;

  String? _moveFromFarmId;
  String? _moveToFarmId;
  int _moveHeads = 40;

  String? _newLotFarmId;
  CattleCategory _newLotCategory = CattleCategory.engorde;
  int _newLotHeads = 90;
  double _newLotWeightKg = 370;
  int _newLotCkg = 6100;

  late TextEditingController _standingPriceController;
  late TextEditingController _carcassPriceController;
  late TextEditingController _lotNameController;

  @override
  void initState() {
    super.initState();
    _snapshot = const OwnerExecutiveConstants().buildInitialSnapshot();
    if (widget.backendFincas.isNotEmpty) {
      _snapshot = _snapshot.alignWithBackendFincas(widget.backendFincas);
    }
    _syncDefaultSelectors();
    _standingPriceController = TextEditingController(
      text: '${_snapshot.marketQuote.standingPricePerKg}',
    );
    _carcassPriceController = TextEditingController(
      text: '${_snapshot.marketQuote.carcassPricePerKg}',
    );
    _lotNameController = TextEditingController(text: 'Ceba Rápida D1');
  }

  @override
  void didUpdateWidget(covariant OwnerCommandCenterPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.backendFincas != oldWidget.backendFincas &&
        widget.backendFincas.isNotEmpty) {
      setState(() {
        _snapshot = _snapshot.alignWithBackendFincas(widget.backendFincas);
        _syncDefaultSelectors();
      });
    }
  }

  void _syncDefaultSelectors() {
    if (_snapshot.farms.isEmpty) return;
    _saleFarmId ??= _snapshot.farms.first.id;
    _moveFromFarmId ??= _snapshot.farms.first.id;
    _moveToFarmId ??= _snapshot.farms.length > 1
        ? _snapshot.farms[1].id
        : _snapshot.farms.first.id;
    _newLotFarmId ??= _snapshot.farms.first.id;
  }

  @override
  void dispose() {
    _standingPriceController.dispose();
    _carcassPriceController.dispose();
    _lotNameController.dispose();
    super.dispose();
  }

  TextStyle _font({
    required double size,
    FontWeight weight = FontWeight.w600,
    Color color = OwnerExecutiveTokens.textPrimary,
    double? letterSpacing,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  void _resetConstants() {
    setState(() {
      var fresh = const OwnerExecutiveConstants().buildInitialSnapshot();
      if (widget.backendFincas.isNotEmpty) {
        fresh = fresh.alignWithBackendFincas(widget.backendFincas);
      }
      _snapshot = fresh;
      _selectedFarmName = null;
      _selectedLot = null;
      _saleFarmId = _snapshot.farms.first.id;
      _moveFromFarmId = _snapshot.farms.first.id;
      _moveToFarmId = _snapshot.farms.length > 1
          ? _snapshot.farms[1].id
          : _snapshot.farms.first.id;
      _newLotFarmId = _snapshot.farms.first.id;
      _standingPriceController.text = '${_snapshot.marketQuote.standingPricePerKg}';
      _carcassPriceController.text = '${_snapshot.marketQuote.carcassPricePerKg}';
    });
  }

  void _applyMarketQuote() {
    final standing = int.tryParse(_standingPriceController.text.trim());
    final carcass = int.tryParse(_carcassPriceController.text.trim());
    if (standing == null || standing <= 0) return;
    final resolvedCarcass =
        (carcass != null && carcass > 0) ? carcass : standing * 2;
    final now = TimeOfDay.now();
    final timeLabel =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    setState(() {
      _snapshot = _snapshot.updateMarketPrices(
        standingPricePerKg: standing,
        carcassPricePerKg: resolvedCarcass,
        updatedAtLabel: timeLabel,
      );
    });
  }

  void _applySaleSimulation() {
    final farmId = _saleFarmId;
    if (farmId == null) return;
    setState(() {
      _snapshot = _snapshot.simulateSale(
        farmId: farmId,
        headsSold: _saleHeads,
        pricePerKg: _snapshot.marketQuote.standingPricePerKg,
      );
    });
  }

  void _applyTransferSimulation() {
    final fromId = _moveFromFarmId;
    final toId = _moveToFarmId;
    if (fromId == null || toId == null || fromId == toId) return;
    setState(() {
      _snapshot = _snapshot.simulateCattleTransfer(
        fromFarmId: fromId,
        toFarmId: toId,
        headsMoved: _moveHeads,
      );
    });
  }

  void _applyNewLotSimulation() {
    final farmId = _newLotFarmId;
    if (farmId == null) return;
    setState(() {
      _snapshot = _snapshot.simulateCreateLot(
        farmId: farmId,
        lotName: _lotNameController.text,
        category: _newLotCategory,
        heads: _newLotHeads,
        avgWeightKg: _newLotWeightKg,
        ckgPerKg: _newLotCkg,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final kpis = _snapshot.kpisFor(
      _horizon,
      selectedFarmName: _selectedFarmName,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 1040;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildFilterAndMarketStrip(isWide),
            const SizedBox(height: 16),
            _buildKpiGrid(kpis, isWide),
            const SizedBox(height: 16),
            _buildCattleExtremesBanner(isWide),
            const SizedBox(height: 16),
            isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 6, child: _buildFarmsBreakdownCard()),
                      const SizedBox(width: 16),
                      Expanded(flex: 6, child: _buildMarketDeskCard()),
                    ],
                  )
                : Column(
                    children: [
                      _buildFarmsBreakdownCard(),
                      const SizedBox(height: 16),
                      _buildMarketDeskCard(),
                    ],
                  ),
            const SizedBox(height: 16),
            _buildSimulationDeckCard(isWide),
            const SizedBox(height: 16),
            isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: _buildLotsCard()),
                      const SizedBox(width: 16),
                      Expanded(flex: 5, child: _buildAlertsCard()),
                    ],
                  )
                : Column(
                    children: [
                      _buildLotsCard(),
                      const SizedBox(height: 16),
                      _buildAlertsCard(),
                    ],
                  ),
            if (_selectedLot != null) ...[
              const SizedBox(height: 16),
              _buildLotDetailPanel(_selectedLot!),
            ],
          ],
        );
      },
    );
  }

  Widget _buildFilterAndMarketStrip(bool isWide) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 10,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: OwnerExecutiveTokens.brandPrimary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'MESA EJECUTIVA',
                      style: _font(
                        size: 11,
                        weight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _snapshot.scopeLabel,
                    style: _font(size: 14, weight: FontWeight.w700),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _horizonChip(HorizonWindow.d30, '30D'),
                  _horizonChip(HorizonWindow.d90, '90D'),
                  _horizonChip(HorizonWindow.cycle, 'CICLO'),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: OwnerExecutiveTokens.bgElevated,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: OwnerExecutiveTokens.borderSubtle,
                      ),
                    ),
                    child: Text(
                      'Pie: \$${_snapshot.marketQuote.standingPricePerKg}/kg · Canal: \$${_snapshot.marketQuote.carcassPricePerKg}/kg',
                      style: _font(
                        size: 12,
                        weight: FontWeight.w700,
                        color: OwnerExecutiveTokens.brandPrimary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _resetConstants,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: Text(
                      'Restablecer',
                      style: _font(
                        size: 12,
                        weight: FontWeight.w600,
                        color: OwnerExecutiveTokens.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _farmFilterChip(null, 'Todas las fincas'),
                ..._snapshot.farms.map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: _farmFilterChip(f.name, '${f.name} (${f.heads} hd)'),
                  ),
                ),
              ],
            ),
          ),
          if (isWide) ...[
            const SizedBox(height: 8),
            Text(
              _snapshot.syncLabel,
              style: _font(
                size: 11.5,
                weight: FontWeight.w500,
                color: OwnerExecutiveTokens.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _horizonChip(HorizonWindow window, String label) {
    final active = _horizon == window;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() => _horizon = window),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? OwnerExecutiveTokens.brandPrimary
              : OwnerExecutiveTokens.bgElevated,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active
                ? OwnerExecutiveTokens.brandPrimary
                : OwnerExecutiveTokens.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: _font(
            size: 11.5,
            weight: FontWeight.w700,
            color: active ? Colors.white : OwnerExecutiveTokens.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _farmFilterChip(String? farmName, String label) {
    final active = _selectedFarmName == farmName;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => setState(() => _selectedFarmName = farmName),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? OwnerExecutiveTokens.brandPrimary.withValues(alpha: 0.1)
              : OwnerExecutiveTokens.bgSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active
                ? OwnerExecutiveTokens.brandPrimary
                : OwnerExecutiveTokens.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: _font(
            size: 12,
            weight: active ? FontWeight.w700 : FontWeight.w500,
            color: active
                ? OwnerExecutiveTokens.brandPrimary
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
                  padding: EdgeInsets.only(right: item == kpis.last ? 0 : 14),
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
        childAspectRatio: 1.55,
      ),
      itemBuilder: (_, index) => _buildKpiCard(kpis[index]),
    );
  }

  Widget _buildKpiCard(ExecutiveKpiItem item) {
    final toneColor = OwnerExecutiveTokens.toneColor(item.tone);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _font(
              size: 11,
              weight: FontWeight.w700,
              color: OwnerExecutiveTokens.textSecondary,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _font(size: 24, weight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            item.delta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _font(
              size: 11.5,
              weight: FontWeight.w600,
              color: toneColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCattleExtremesBanner(bool isWide) {
    final maxFarm = _snapshot.highestCattleFarm;
    final minFarm = _snapshot.lowestCattleFarm;
    if (maxFarm == null || minFarm == null) return const SizedBox.shrink();

    final maxCard = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: OwnerExecutiveTokens.profit.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: OwnerExecutiveTokens.profit.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.trending_up,
              color: OwnerExecutiveTokens.profit,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FINCA CON MAYOR GANADO',
                  style: _font(
                    size: 11,
                    weight: FontWeight.w700,
                    color: OwnerExecutiveTokens.profit,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${maxFarm.name} · ${maxFarm.heads} cabezas',
                  style: _font(size: 15, weight: FontWeight.w800),
                ),
                Text(
                  'Costo día: \$${maxFarm.dailyCostMillions.toStringAsFixed(2)} M · Prom./hd: \$${maxFarm.avgValuePerHeadMillions.toStringAsFixed(2)} M',
                  style: _font(
                    size: 11.5,
                    weight: FontWeight.w500,
                    color: OwnerExecutiveTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final minCard = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: OwnerExecutiveTokens.warning.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: OwnerExecutiveTokens.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: OwnerExecutiveTokens.warning,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FINCA CON MENOR GANADO',
                  style: _font(
                    size: 11,
                    weight: FontWeight.w700,
                    color: OwnerExecutiveTokens.warning,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${minFarm.name} · ${minFarm.heads} cabezas',
                  style: _font(size: 15, weight: FontWeight.w800),
                ),
                Text(
                  'Costo día: \$${minFarm.dailyCostMillions.toStringAsFixed(2)} M · Prom./hd: \$${minFarm.avgValuePerHeadMillions.toStringAsFixed(2)} M',
                  style: _font(
                    size: 11.5,
                    weight: FontWeight.w500,
                    color: OwnerExecutiveTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (isWide) {
      return Row(
        children: [
          Expanded(child: maxCard),
          const SizedBox(width: 14),
          Expanded(child: minCard),
        ],
      );
    }
    return Column(
      children: [
        maxCard,
        const SizedBox(height: 12),
        minCard,
      ],
    );
  }

  Widget _buildFarmsBreakdownCard() {
    final totalHeads = _snapshot.totalHeads;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ganado y Costo Diario por Finca',
                style: _font(size: 15, weight: FontWeight.w700),
              ),
              Text(
                'Prom. ${_snapshot.avgHeadsPerFarm.round()} hd/finca',
                style: _font(
                  size: 12,
                  weight: FontWeight.w700,
                  color: OwnerExecutiveTokens.brandPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 118,
                height: 118,
                child: CustomPaint(
                  painter: _CattleRingPainter(
                    farms: _snapshot.farms,
                    totalHeads: totalHeads,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$totalHeads',
                          style: _font(size: 18, weight: FontWeight.w800),
                        ),
                        Text(
                          'TOTAL HD',
                          style: _font(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: OwnerExecutiveTokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: _snapshot.farms.map((farm) {
                    final pct = totalHeads > 0
                        ? ((farm.heads / totalHeads) * 100).round()
                        : 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: farm.accentColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  farm.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _font(
                                    size: 12.5,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Costo día: \$${farm.dailyCostMillions.toStringAsFixed(2)} M · Ganancia: \$${farm.periodGainMillions.toStringAsFixed(0)} M',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _font(
                                    size: 11,
                                    weight: FontWeight.w500,
                                    color: OwnerExecutiveTokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${farm.heads} hd',
                                style: _font(
                                  size: 12.5,
                                  weight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '$pct%',
                                style: _font(
                                  size: 11,
                                  weight: FontWeight.w600,
                                  color: OwnerExecutiveTokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMarketDeskCard() {
    final quote = _snapshot.marketQuote;
    final margin = _snapshot.weightedMarginPerKg;
    final marginTone = margin >= 1400
        ? MetricTone.profit
        : (margin >= 700 ? MetricTone.warning : MetricTone.risk);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Banca y Precios de Carne al Día',
                style: _font(size: 15, weight: FontWeight.w700),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: OwnerExecutiveTokens.profit.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${quote.dailyChangePercent >= 0 ? '+' : ''}${quote.dailyChangePercent.toStringAsFixed(1)}% día',
                  style: _font(
                    size: 11,
                    weight: FontWeight.w700,
                    color: OwnerExecutiveTokens.profit,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${quote.marketSource} · Act. ${quote.updatedAtLabel}',
            style: _font(
              size: 11.5,
              weight: FontWeight.w500,
              color: OwnerExecutiveTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _miniMetricBox(
                  title: 'PATRIMONIO EN PIE',
                  value:
                      '\$${_snapshot.totalStandingValueMillions.toStringAsFixed(0)} M',
                  subtitle: 'CKG prom. \$${_snapshot.weightedCkgPerKg}/kg',
                  tone: MetricTone.neutral,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _miniMetricBox(
                  title: 'MARGEN POR KG',
                  value: '${margin >= 0 ? '+' : ''}\$$margin/kg',
                  subtitle: 'Frente a pie \$${quote.standingPricePerKg}/kg',
                  tone: marginTone,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _standingPriceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Precio pie al día (\$/kg)',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _carcassPriceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Precio canal al día (\$/kg)',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: _applyMarketQuote,
                style: ElevatedButton.styleFrom(
                  backgroundColor: OwnerExecutiveTokens.brandPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Actualizar',
                  style: _font(
                    size: 12,
                    weight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniMetricBox({
    required String title,
    required String value,
    required String subtitle,
    required MetricTone tone,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: _font(
              size: 10,
              weight: FontWeight.w700,
              color: OwnerExecutiveTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: _font(
              size: 17,
              weight: FontWeight.w800,
              color: OwnerExecutiveTokens.toneColor(tone),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: _font(
              size: 11,
              weight: FontWeight.w500,
              color: OwnerExecutiveTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimulationDeckCard(bool isWide) {
    final farms = _snapshot.farms;
    if (farms.isEmpty) return const SizedBox.shrink();

    final saleBlock = _simulationBox(
      title: 'Simular Venta de Ganado',
      subtitle: 'Descuenta cabezas, ajusta costo diario y suma ganancia',
      actionLabel: 'Ejecutar Venta',
      onAction: _applySaleSimulation,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _saleFarmId,
          decoration: const InputDecoration(
            labelText: 'Finca de salida',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: farms
              .map(
                (f) => DropdownMenuItem(
                  value: f.id,
                  child: Text('${f.name} (${f.heads} hd)', overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _saleFarmId = v),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Text('Cabezas: $_saleHeads hd', style: _font(size: 12, weight: FontWeight.w700)),
            Expanded(
              child: Slider(
                value: _saleHeads.toDouble().clamp(5, 300),
                min: 5,
                max: 300,
                divisions: 59,
                activeColor: OwnerExecutiveTokens.brandPrimary,
                onChanged: (val) => setState(() => _saleHeads = val.round()),
              ),
            ),
          ],
        ),
      ],
    );

    final moveBlock = _simulationBox(
      title: 'Simular Movimiento entre Fincas',
      subtitle: 'Traslada ganado y reasigna costo diario entre fincas',
      actionLabel: 'Mover Ganado',
      onAction: _applyTransferSimulation,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _moveFromFarmId,
          decoration: const InputDecoration(
            labelText: 'Finca origen',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: farms
              .map(
                (f) => DropdownMenuItem(
                  value: f.id,
                  child: Text('${f.name} (${f.heads} hd)', overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _moveFromFarmId = v),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _moveToFarmId,
          decoration: const InputDecoration(
            labelText: 'Finca destino',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: farms
              .map(
                (f) => DropdownMenuItem(
                  value: f.id,
                  child: Text('${f.name} (${f.heads} hd)', overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _moveToFarmId = v),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text('Traslado: $_moveHeads hd', style: _font(size: 12, weight: FontWeight.w700)),
            Expanded(
              child: Slider(
                value: _moveHeads.toDouble().clamp(5, 250),
                min: 5,
                max: 250,
                divisions: 49,
                activeColor: OwnerExecutiveTokens.brandPrimary,
                onChanged: (val) => setState(() => _moveHeads = val.round()),
              ),
            ),
          ],
        ),
      ],
    );

    final newLotBlock = _simulationBox(
      title: 'Simular Creación de Lote',
      subtitle: 'Agrega un lote nuevo y actualiza inventario y costo diario',
      actionLabel: 'Crear Lote',
      onAction: _applyNewLotSimulation,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _newLotFarmId,
          decoration: const InputDecoration(
            labelText: 'Finca',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: farms
              .map(
                (f) => DropdownMenuItem(
                  value: f.id,
                  child: Text(f.name, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _newLotFarmId = v),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _lotNameController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del lote',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<CattleCategory>(
                initialValue: _newLotCategory,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: CattleCategory.values
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(c.name.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _newLotCategory = v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text('Lote: $_newLotHeads hd · ${_newLotWeightKg.round()} kg · CKG \$$_newLotCkg',
                style: _font(size: 11.5, weight: FontWeight.w700)),
          ],
        ),
        Slider(
          value: _newLotHeads.toDouble().clamp(20, 400),
          min: 20,
          max: 400,
          divisions: 38,
          activeColor: OwnerExecutiveTokens.brandPrimary,
          onChanged: (val) => setState(() {
            _newLotHeads = val.round();
            _newLotWeightKg = 310 + ((_newLotHeads % 120) * 1.1);
            _newLotCkg = 5850 + ((_newLotHeads % 10) * 110);
          }),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Laboratorio de Flujo Operativo (Simulación en Vivo)',
            style: _font(size: 15, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Prueba ventas, movimientos entre fincas o creación de lotes y observa cómo cambian las métricas y el inventario.',
            style: _font(
              size: 12,
              weight: FontWeight.w500,
              color: OwnerExecutiveTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: saleBlock),
                    const SizedBox(width: 14),
                    Expanded(child: moveBlock),
                    const SizedBox(width: 14),
                    Expanded(child: newLotBlock),
                  ],
                )
              : Column(
                  children: [
                    saleBlock,
                    const SizedBox(height: 12),
                    moveBlock,
                    const SizedBox(height: 12),
                    newLotBlock,
                  ],
                ),
        ],
      ),
    );
  }

  Widget _simulationBox({
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: _font(size: 13.5, weight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: _font(
              size: 11,
              weight: FontWeight.w500,
              color: OwnerExecutiveTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: onAction,
            style: ElevatedButton.styleFrom(
              backgroundColor: OwnerExecutiveTokens.brandPrimary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              actionLabel,
              style: _font(
                size: 12,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLotsCard() {
    final visibleLots = _selectedFarmName == null
        ? _snapshot.lots
        : _snapshot.lots.where((l) => l.farmName == _selectedFarmName).toList();
    final refPrice = _snapshot.marketQuote.standingPricePerKg;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lotes Activos y Margen vs. Mercado',
            style: _font(size: 15, weight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          ...visibleLots.map((lot) {
            final isSelected = _selectedLot?.id == lot.id;
            final margin = lot.marginPerKg(refPrice);
            final color = OwnerExecutiveTokens.toneColor(lot.tone);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() => _selectedLot = lot),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: OwnerExecutiveTokens.bgElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? OwnerExecutiveTokens.brandPrimary
                          : OwnerExecutiveTokens.borderSubtle,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${lot.lotName} (${lot.farmName}) · ${lot.heads} hd · ${lot.avgWeightKg.toStringAsFixed(0)} kg',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _font(size: 12, weight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'CKG \$${lot.ckgPerKg} | ${margin >= 0 ? '+' : ''}\$$margin/kg',
                        style: _font(
                          size: 12,
                          weight: FontWeight.w700,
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

  Widget _buildAlertsCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: OwnerExecutiveTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pulso de Fincas y Desviaciones',
            style: _font(size: 15, weight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          ..._snapshot.alerts.map((alert) {
            final color = OwnerExecutiveTokens.toneColor(alert.tone);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: OwnerExecutiveTokens.bgElevated,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: color.withValues(alpha: 0.45)),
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
                          style: _font(
                            size: 12,
                            weight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        alert.badge,
                        style: _font(
                          size: 11,
                          weight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    alert.detail,
                    style: _font(
                      size: 11.5,
                      weight: FontWeight.w500,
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

  Widget _buildLotDetailPanel(LotEfficiencyRow lot) {
    final refPrice = _snapshot.marketQuote.standingPricePerKg;
    final valueM = lot.estimatedValueMillions(refPrice);
    final plus300M = lot.sensitivityMillions(300);
    final minus300M = lot.sensitivityMillions(-300);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OwnerExecutiveTokens.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: OwnerExecutiveTokens.brandPrimary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${lot.lotName} · ${lot.farmName} (${lot.categoryLabel}) · Meta ${lot.targetWeightKg.toStringAsFixed(0)} kg',
                style: _font(size: 13, weight: FontWeight.w700),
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
                style: _font(
                  size: 12,
                  weight: FontWeight.w700,
                  color: OwnerExecutiveTokens.profit,
                ),
              ),
              Text(
                'Sensibilidad +\$300/kg: +\$${plus300M.toStringAsFixed(1)} M',
                style: _font(size: 12, weight: FontWeight.w600),
              ),
              Text(
                'Sensibilidad -\$300/kg: \$${minus300M.toStringAsFixed(1)} M',
                style: _font(
                  size: 12,
                  weight: FontWeight.w600,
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

class _CattleRingPainter extends CustomPainter {
  final List<FarmVariableState> farms;
  final int totalHeads;

  const _CattleRingPainter({
    required this.farms,
    required this.totalHeads,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 14.0;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    final basePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = OwnerExecutiveTokens.bgElevated;
    canvas.drawArc(rect, 0, math.pi * 2, false, basePaint);

    if (totalHeads <= 0 || farms.isEmpty) return;

    var startAngle = -math.pi / 2;
    for (final farm in farms) {
      if (farm.heads <= 0) continue;
      final sweep = (farm.heads / totalHeads) * math.pi * 2;
      final segPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt
        ..color = farm.accentColor;
      canvas.drawArc(rect, startAngle, sweep * 0.94, false, segPaint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _CattleRingPainter oldDelegate) {
    return oldDelegate.farms != farms || oldDelegate.totalHeads != totalHeads;
  }
}

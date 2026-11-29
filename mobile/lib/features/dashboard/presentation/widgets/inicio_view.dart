import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/theme/gavac_colors.dart';
import '../../data/services/alerts_api_service.dart';
import '../../data/services/dashboard_api_service.dart';
import '../dashboard_modules.dart';

/// Página de inicio: finca activa, bienvenida por rol, accesos rápidos, composición visual, indicadores y promedios.
class InicioView extends StatefulWidget {
  const InicioView({
    super.key,
    required this.onOpenModule,
    this.alertas,
    this.onOpenAlerts,
    this.refreshToken = 0,
    this.repository = const DashboardApiService(),
  });

  final ValueChanged<int> onOpenModule;
  final List<Alerta>? alertas;
  final VoidCallback? onOpenAlerts;
  final int refreshToken;
  final DashboardRepository repository;

  @override
  State<InicioView> createState() => _InicioViewState();
}

class _InicioViewState extends State<InicioView> {
  DashboardSummary? _summary;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(InicioView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final summary = await widget.repository.summary();
      if (mounted) setState(() => _summary = summary);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userName = AppSession.userName.isNotEmpty
        ? AppSession.userName
        : 'Usuario';
    final userRoleLabel = switch (AppSession.role) {
      'DUENO' => 'Dueño / Ganadero',
      'ADMIN' => 'Administrador',
      'MAYORDOMO' => 'Trabajador de Campo',
      'VETERINARIO' => 'Veterinario',
      _ => 'Usuario Autorizado',
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 800;
        return RefreshIndicator(
          onRefresh: _load,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(isCompact ? 16 : 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Header(farmName: _summary?.farmName ?? AppSession.farmName),
                const SizedBox(height: 24),
                _WelcomeBanner(
                  userName: userName,
                  userRole: userRoleLabel,
                  isCompact: isCompact,
                ),
                const SizedBox(height: 28),
                _QuickActionsSection(onOpenModule: widget.onOpenModule),
                const SizedBox(height: 28),
                if (_error != null)
                  _ErrorBanner(message: _error!, onRetry: _load)
                else ...[
                  _StatCards(
                    summary: _summary,
                    loading: _loading,
                    onOpenModule: widget.onOpenModule,
                    alertas: widget.alertas,
                    onOpenAlerts: widget.onOpenAlerts,
                  ),
                  const SizedBox(height: 24),
                  _HatoCompositionCard(summary: _summary, loading: _loading),
                  const SizedBox(height: 24),
                  _Averages(summary: _summary, loading: _loading),
                  const SizedBox(height: 24),
                  _RecentAlertsTimeline(
                    alertas: widget.alertas,
                    onOpenAlerts: widget.onOpenAlerts,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

String _number(double value) {
  final text = value.toStringAsFixed(1);
  return (text.endsWith('.0') ? text.substring(0, text.length - 2) : text)
      .replaceAll('.', ',');
}

String _plural(int count, String singular, String plural) =>
    '$count ${count == 1 ? singular : plural}';

class _Header extends StatelessWidget {
  const _Header({required this.farmName});

  final String farmName;

  String get _currentDateText {
    final now = DateTime.now();
    final months = [
      'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ];
    final days = ['Domingo', 'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado'];
    final dayName = days[now.weekday % 7];
    final monthName = months[now.month - 1];
    return '$dayName, ${now.day} de $monthName de ${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 16,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/imagenes/imagenLogoNuevo.png',
                  height: 36,
                  errorBuilder: (context, error, stackTrace) => const SizedBox(),
                ),
                const SizedBox(width: 10),
                Text(
                  'Panel Principal',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: GavacColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _currentDateText,
              style: GoogleFonts.plusJakartaSans(fontSize: 13, color: GavacColors.textSecondary, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: GavacColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  farmName.isNotEmpty ? farmName : 'Sin finca asignada',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    color: GavacColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({
    required this.userName,
    required this.userRole,
    required this.isCompact,
  });

  final String userName;
  final String userRole;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: isCompact ? 200 : 230,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        image: DecorationImage(
          image: const AssetImage('assets/imagenes/imagenInicio.jpg'),
          fit: BoxFit.cover,
          onError: (exception, stackTrace) {},
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              GavacColors.primary.withValues(alpha: 0.95),
              GavacColors.primary.withValues(alpha: 0.65),
              Colors.transparent,
            ],
          ),
        ),
        padding: EdgeInsets.all(isCompact ? 20 : 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                userRole.toUpperCase(),
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Hola, $userName',
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontSize: isCompact ? 24 : 32,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Consulta el estado de tu activo ganadero y realiza tus actividades diarias.',
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionsSection extends StatelessWidget {
  const _QuickActionsSection({required this.onOpenModule});

  final ValueChanged<int> onOpenModule;

  @override
  Widget build(BuildContext context) {
    final actions = [
      (
        'Registrar animal',
        Icons.add_circle_outline,
        const Color(0xFF10B981),
        const Color(0xFFECFDF5),
        DashboardModules.registro,
      ),
      (
        'Consultar ganado',
        Icons.pets_outlined,
        const Color(0xFF2563EB),
        const Color(0xFFEFF6FF),
        DashboardModules.registro,
      ),
      (
        'Atención sanitaria',
        Icons.medical_services_outlined,
        const Color(0xFF059669),
        const Color(0xFFECFDF5),
        DashboardModules.sanidad,
      ),
      (
        'Registrar producción',
        Icons.water_drop_outlined,
        const Color(0xFF0284C7),
        const Color(0xFFF0F9FF),
        DashboardModules.produccion,
      ),
      (
        'Consultar reportes',
        Icons.bar_chart_outlined,
        const Color(0xFF7C3AED),
        const Color(0xFFF5F3FF),
        DashboardModules.reportes,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Accesos Rápidos',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: GavacColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: actions.map((act) {
              return Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: InkWell(
                  onTap: () => onOpenModule(act.$5),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF1F5F9)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: act.$4,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(act.$2, color: act.$3, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          act.$1,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: GavacColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _HatoCompositionCard extends StatelessWidget {
  const _HatoCompositionCard({required this.summary, required this.loading});

  final DashboardSummary? summary;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final s = summary ?? const DashboardSummary();
    final total = s.totalAnimales > 0 ? s.totalAnimales : 1;
    final hembrasPercent = (s.hembras * 100 / total).clamp(0, 100).toDouble();
    final machosPercent = (s.machos * 100 / total).clamp(0, 100).toDouble();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(
                'Composición Visual del Hato',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: GavacColors.primary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${s.totalAnimales} Activos',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF059669),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  Expanded(
                    flex: hembrasPercent.round(),
                    child: Container(color: const Color(0xFFEC4899)),
                  ),
                  Expanded(
                    flex: machosPercent.round() > 0 ? machosPercent.round() : 1,
                    child: Container(color: const Color(0xFF2563EB)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 20,
            runSpacing: 10,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEC4899),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Hembras: ${s.hembras} (${hembrasPercent.toStringAsFixed(0)}%)',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: GavacColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2563EB),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Machos: ${s.machos} (${machosPercent.toStringAsFixed(0)}%)',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: GavacColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentAlertsTimeline extends StatelessWidget {
  const _RecentAlertsTimeline({this.alertas, this.onOpenAlerts});

  final List<Alerta>? alertas;
  final VoidCallback? onOpenAlerts;

  @override
  Widget build(BuildContext context) {
    final list = alertas ?? [];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(
                'Actividad Reciente y Alertas Sanitaras',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: GavacColors.primary,
                ),
              ),
              if (onOpenAlerts != null)
                TextButton(
                  onPressed: onOpenAlerts,
                  child: Text(
                    'Ver todas (${list.length})',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: GavacColors.primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'No hay alertas prioritarias registradas.',
                  style: GoogleFonts.plusJakartaSans(color: GavacColors.textMuted, fontSize: 13),
                ),
              ),
            )
          else
            Column(
              children: list.take(3).map((alerta) {
                final isHigh = alerta.esAlta;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isHigh ? const Color(0xFFFEF2F2) : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isHigh ? Icons.warning_amber_rounded : Icons.info_outline,
                        color: isHigh ? const Color(0xFFDC2626) : const Color(0xFFD97706),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              alerta.titulo,
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: isHigh ? const Color(0xFFDC2626) : const Color(0xFFD97706),
                              ),
                            ),
                            Text(
                              alerta.detalle,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: GavacColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, color: GavacColors.textMuted),
          const SizedBox(height: 8),
          Text(
            'No se pudo cargar el resumen: $message',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Intentar de nuevo'),
          ),
        ],
      ),
    );
  }
}

class _StatCards extends StatelessWidget {
  const _StatCards({
    required this.summary,
    required this.loading,
    required this.onOpenModule,
    this.alertas,
    this.onOpenAlerts,
  });

  final List<Alerta>? alertas;
  final VoidCallback? onOpenAlerts;
  final DashboardSummary? summary;
  final bool loading;
  final ValueChanged<int> onOpenModule;

  @override
  Widget build(BuildContext context) {
    final s = summary ?? const DashboardSummary();
    String value(int number) => loading && summary == null ? '…' : '$number';

    final cards = [
      _StatCard(
        title: 'TOTAL ANIMALES',
        value: value(s.totalAnimales),
        detail:
            '${_plural(s.hembras, 'hembra', 'hembras')} · '
            '${_plural(s.machos, 'macho', 'machos')}',
        icon: Icons.grid_view,
        iconColor: const Color(0xFF2563EB),
        iconBg: const Color(0xFFEFF6FF),
        onTap: () => onOpenModule(DashboardModules.registro),
      ),
      _StatCard(
        title: 'EN TRATAMIENTO',
        value: value(s.animalesEnTratamiento),
        detail: 'Animales con tratamiento activo',
        icon: Icons.shield_outlined,
        iconColor: const Color(0xFF059669),
        iconBg: const Color(0xFFECFDF5),
        onTap: () => onOpenModule(DashboardModules.sanidad),
      ),
      _StatCard(
        title: 'VACAS GESTANTES',
        value: value(s.vacasGestantes),
        detail: s.partosProximos == 0
            ? 'Sin partos en los próximos 30 días'
            : '${_plural(s.partosProximos, 'parto', 'partos')} en 30 días',
        icon: Icons.favorite_border,
        iconColor: const Color(0xFFDC2626),
        iconBg: const Color(0xFFFEF2F2),
        onTap: () => onOpenModule(DashboardModules.reproduccion),
      ),
      _StatCard(
        title: 'ALERTAS',
        value: alertas == null ? '…' : '${alertas!.length}',
        detail: alertas == null
            ? 'Cargando alarmas'
            : alertas!.isEmpty
            ? 'Todo en orden'
            : '${_plural(alertas!.where((a) => a.esAlta).length, 'urgente', 'urgentes')} · toca para ver',
        icon: Icons.warning_amber_rounded,
        iconColor: const Color(0xFFD97706),
        iconBg: const Color(0xFFFFFBEB),
        onTap: onOpenAlerts,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 800;
        final columns = compact ? (constraints.maxWidth < 420 ? 1 : 2) : 4;
        final spacing = compact ? 12.0 : 20.0;
        final cardWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: 12,
          children: [
            for (final card in cards) SizedBox(width: cardWidth, child: card),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.detail,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    this.onTap,
  });

  final String title;
  final String value;
  final String detail;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: GavacColors.textSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: GavacColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              detail,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: GavacColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Averages extends StatelessWidget {
  const _Averages({required this.summary, required this.loading});

  final DashboardSummary? summary;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    String show(String? text) => loading && s == null ? '…' : (text ?? '—');

    final items = [
      (
        Icons.monitor_weight_outlined,
        'Peso promedio del hato',
        show(
          s?.pesoPromedioKg == null
              ? null
              : '${_number(s!.pesoPromedioKg!)} kg',
        ),
      ),
      (
        Icons.water_drop_outlined,
        'Promedio por ordeño (30 días)',
        show(
          s?.lechePromedioOrdeno == null
              ? null
              : '${_number(s!.lechePromedioOrdeno!)} L',
        ),
      ),
      (
        Icons.local_drink_outlined,
        'Leche producida (30 días)',
        show(s == null ? null : '${_number(s.lecheLitros30Dias)} L'),
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Promedios de la finca',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: GavacColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 32,
            runSpacing: 16,
            children: [
              for (final (icon, label, value) in items)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: GavacColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: GavacColors.primary, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: GavacColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          value,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: GavacColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

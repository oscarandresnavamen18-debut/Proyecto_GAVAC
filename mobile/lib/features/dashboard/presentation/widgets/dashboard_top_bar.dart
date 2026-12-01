import 'package:material_ui/material_ui.dart';

import '../../../../core/session/app_session.dart';
import '../../../../core/theme/gavac_colors.dart';

class DashboardTopBar extends StatelessWidget {
  const DashboardTopBar({
    super.key,
    required this.isCompact,
    this.alertCount = 0,
    this.hasHighAlert = false,
    this.onAlerts,
    this.onToggleSidebar,
    this.isSidebarCollapsed = false,
    this.onLogout,
  });

  final bool isCompact;
  final int alertCount;
  final bool hasHighAlert;
  final VoidCallback? onAlerts;
  final VoidCallback? onToggleSidebar;
  final bool isSidebarCollapsed;
  final VoidCallback? onLogout;

  static String initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  static String _roleLabel(String? role) {
    switch (role?.toUpperCase()) {
      case 'DUENO':
        return 'Dueño';
      case 'ADMIN':
        return 'Administrador';
      default:
        return (role != null && role.trim().isNotEmpty)
            ? role.trim()
            : 'Usuario';
    }
  }

  @override
  Widget build(BuildContext context) {
    final userName = AppSession.userName.isNotEmpty
        ? AppSession.userName
        : 'Usuario';
    final emailText = (AppSession.userEmail != null &&
            AppSession.userEmail!.trim().isNotEmpty)
        ? AppSession.userEmail!.trim()
        : 'Sin correo registrado';
    final roleText = _roleLabel(AppSession.role);
    final farmText = AppSession.farmName.trim().isNotEmpty
        ? AppSession.farmName.trim()
        : 'Sin finca asignada';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 8 : 32,
        vertical: 12,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          if (isCompact)
            IconButton(
              tooltip: 'Abrir menú',
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const Icon(Icons.menu, color: GavacColors.primary),
            )
          else
            IconButton(
              tooltip: isSidebarCollapsed ? 'Expandir menú' : 'Contraer menú',
              onPressed: onToggleSidebar,
              icon: const Icon(Icons.menu, color: GavacColors.primary, size: 24),
            ),
          SizedBox(width: isCompact ? 4 : 16),
          Expanded(
            child: Text(
              'Panel Principal',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isCompact ? 18 : 20,
                fontWeight: FontWeight.w700,
                color: GavacColors.textPrimary,
              ),
            ),
          ),
          IconButton(
            tooltip: alertCount == 0
                ? 'Alarmas: todo en orden'
                : 'Alarmas: $alertCount pendientes',
            onPressed: onAlerts,
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFF1F5F9),
            ),
            icon: Badge(
              isLabelVisible: alertCount > 0,
              label: Text(alertCount > 99 ? '99+' : '$alertCount'),
              backgroundColor: hasHighAlert
                  ? const Color(0xFFDC2626)
                  : const Color(0xFFD97706),
              child: Icon(
                alertCount > 0
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none_outlined,
                color: const Color(0xFF64748B),
                size: 22,
              ),
            ),
          ),
          SizedBox(width: isCompact ? 4 : 16),
          PopupMenuButton<String>(
            tooltip: 'Información de cuenta y sesión',
            offset: const Offset(0, 46),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            onSelected: (value) {
              if (value == 'logout') {
                onLogout?.call();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      userName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: GavacColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      emailText,
                      style: const TextStyle(
                        fontSize: 12,
                        color: GavacColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: GavacColors.successBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            roleText,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: GavacColors.successText,
                            ),
                          ),
                        ),
                        if (AppSession.isOfflineSession) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: GavacColors.warningBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Sin conexión',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.agriculture_outlined,
                          size: 14,
                          color: GavacColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            farmText,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: GavacColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 18, color: Color(0xFFDC2626)),
                    SizedBox(width: 8),
                    Text(
                      'Cerrar Sesión',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: GavacColors.primary,
                  child: Text(
                    initials(AppSession.userName),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                if (!isCompact) ...[
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: GavacColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.grey,
                    size: 20,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

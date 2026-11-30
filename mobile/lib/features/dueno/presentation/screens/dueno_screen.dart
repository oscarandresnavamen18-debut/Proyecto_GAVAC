import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../animales/presentation/screens/animales_screen.dart';
import '../../../animales/presentation/screens/potreros_screen.dart';
import '../../../insumos/presentation/screens/inventario_screen.dart';
import '../../../owner_dashboard/owner_command_center_page.dart';
import '../../data/models/dueno_models.dart';
import '../../data/services/dueno_api_service.dart';
import '../widgets/asignacion_fincas_tab.dart';
import '../widgets/gestion_administradores_tab.dart';
import '../widgets/gestion_fincas_dueno_tab.dart';
import '../widgets/gestion_permisos_tab.dart';
import '../widgets/gestion_usuarios_dueno_tab.dart';

class _AlwaysMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _AlwaysMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) async {
    return const DefaultMaterialLocalizations();
  }

  @override
  bool shouldReload(_AlwaysMaterialLocalizationsDelegate old) => false;
}

class DuenoScreen extends StatefulWidget {
  final DuenoRepository repository;

  const DuenoScreen({super.key, this.repository = const DuenoApiService()});

  @override
  State<DuenoScreen> createState() => _DuenoScreenState();
}

class _DuenoScreenState extends State<DuenoScreen> {
  static const Color primaryColor = Color(0xFF1A3A32);
  static const Color backgroundColor = Color(0xFFF8FAFC);
  static const Color cardColor = Colors.white;
  static const Color borderColor = Color(0xFFE2E8F0);
  static const Color textMuted = Color(0xFF475569);

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _selectedMainMode = 0;
  int _selectedAdminSubTab = 0;
  Widget? _activeModal;

  List<FincaDuenoModel> _fincas = [];
  List<UsuarioDuenoModel> _usuarios = [];

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  void _openModal(Widget modalWidget) {
    setState(() {
      _activeModal = modalWidget;
    });
  }

  void _closeModal() {
    setState(() {
      _activeModal = null;
    });
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _navigateFromDrawer(Widget destination) {
    Navigator.of(context).pop();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => destination));
  }

  Future<void> _loadAllData() async {
    final results = await Future.wait([
      widget.repository.listFincas(),
      widget.repository.listUsuarios(),
    ]);
    if (!mounted) return;
    final fincas = results[0] as List<FincaDuenoModel>;
    final usuarios = results[1] as List<UsuarioDuenoModel>;

    setState(() {
      _fincas = fincas;
      _usuarios = usuarios;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Localizations(
      locale: const Locale('es', 'CO'),
      delegates: const [
        _AlwaysMaterialLocalizationsDelegate(),
        DefaultWidgetsLocalizations.delegate,
      ],
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Scaffold(
              key: _scaffoldKey,
              backgroundColor: backgroundColor,
              drawer: _buildOwnerDrawer(),
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 24.0,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1400),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeader(),
                          const SizedBox(height: 18),
                          _buildModeSelector(),
                          const SizedBox(height: 18),
                          if (_selectedMainMode == 0)
                            OwnerCommandCenterPage(backendFincas: _fincas)
                          else ...[
                            _buildAdminSubTabs(),
                            const SizedBox(height: 16),
                            _buildAdminSubTabContent(),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_activeModal != null) ...[
              Positioned.fill(
                child: GestureDetector(
                  onTap: _closeModal,
                  child: Container(color: Colors.black.withValues(alpha: 0.5)),
                ),
              ),
              Center(
                child: Material(
                  type: MaterialType.transparency,
                  child: _activeModal!,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOwnerDrawer() {
    return Drawer(
      backgroundColor: cardColor,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: primaryColor,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Operación en Campo',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Registro de ganado/lotes, potreros e inventario disponible cuando lo requieras.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.pets_outlined, color: primaryColor),
              title: Text(
                'Ganado y Lotes',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                ),
              ),
              subtitle: Text(
                'Registro y consulta de animales y lotes',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: textMuted,
                ),
              ),
              onTap: () => _navigateFromDrawer(const AnimalesScreen()),
            ),
            const Divider(color: borderColor, height: 1),
            ListTile(
              leading: const Icon(Icons.grass_outlined, color: primaryColor),
              title: Text(
                'Potreros y Movimientos',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                ),
              ),
              subtitle: Text(
                'Control de potreros y traslados',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: textMuted,
                ),
              ),
              onTap: () => _navigateFromDrawer(const PotrerosScreen()),
            ),
            const Divider(color: borderColor, height: 1),
            ListTile(
              leading: const Icon(
                Icons.inventory_2_outlined,
                color: primaryColor,
              ),
              title: Text(
                'Inventario e Insumos',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                ),
              ),
              subtitle: Text(
                'Existencias y control de insumos',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: textMuted,
                ),
              ),
              onTap: () => _navigateFromDrawer(const InventarioScreen()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        image: DecorationImage(
          image: const AssetImage('assets/imagenes/imagenganado.png'),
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
              primaryColor.withValues(alpha: 0.96),
              primaryColor.withValues(alpha: 0.80),
              primaryColor.withValues(alpha: 0.40),
            ],
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
        child: Row(
          children: [
            IconButton(
              onPressed: _openDrawer,
              tooltip: 'Menú de operación e inventario',
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.menu_rounded, size: 24),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.workspace_premium_outlined,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Módulo Dueño / Ganadero',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Indicadores consolidados, banca de carne al día, flujo de fincas y control de acceso.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeSelector() {
    final modes = [
      {'icon': Icons.insights_outlined, 'label': 'Resumen Ejecutivo'},
      {'icon': Icons.admin_panel_settings_outlined, 'label': 'Administración'},
    ];

    return Row(
      children: List.generate(modes.length, (index) {
        final isSelected = _selectedMainMode == index;
        final mode = modes[index];
        return Padding(
          padding: EdgeInsets.only(right: index == 0 ? 10 : 0),
          child: InkWell(
            onTap: () => setState(() => _selectedMainMode = index),
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? primaryColor : cardColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? primaryColor : borderColor,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    mode['icon'] as IconData,
                    size: 18,
                    color: isSelected ? Colors.white : primaryColor,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    mode['label'] as String,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: isSelected ? Colors.white : primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildAdminSubTabs() {
    final subTabs = [
      {'icon': Icons.admin_panel_settings_outlined, 'label': 'Administradores'},
      {'icon': Icons.agriculture_outlined, 'label': 'Fincas'},
      {'icon': Icons.people_outline, 'label': 'Usuarios'},
      {'icon': Icons.link_outlined, 'label': 'Asignaciones'},
      {'icon': Icons.shield_outlined, 'label': 'Permisos por Módulo'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(subTabs.length, (index) {
          final isSelected = _selectedAdminSubTab == index;
          final tab = subTabs[index];
          return Padding(
            padding: EdgeInsets.only(right: index == subTabs.length - 1 ? 0 : 8),
            child: InkWell(
              onTap: () => setState(() => _selectedAdminSubTab = index),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? primaryColor.withValues(alpha: 0.12)
                      : cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? primaryColor : borderColor,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      tab['icon'] as IconData,
                      size: 16,
                      color: isSelected ? primaryColor : textMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      tab['label'] as String,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? primaryColor : textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildAdminSubTabContent() {
    switch (_selectedAdminSubTab) {
      case 0:
        return GestionAdministradoresTab(
          repository: widget.repository,
          fincas: _fincas,
          onRefresh: _loadAllData,
          onOpenModal: _openModal,
          onCloseModal: _closeModal,
        );
      case 1:
        return GestionFincasDuenoTab(
          repository: widget.repository,
          onRefresh: _loadAllData,
          onOpenModal: _openModal,
          onCloseModal: _closeModal,
        );
      case 2:
        return GestionUsuariosDuenoTab(
          repository: widget.repository,
          fincas: _fincas,
          onRefresh: _loadAllData,
          onOpenModal: _openModal,
          onCloseModal: _closeModal,
        );
      case 3:
        return AsignacionFincasTab(
          repository: widget.repository,
          fincas: _fincas,
          usuarios: _usuarios,
          onRefresh: _loadAllData,
        );
      case 4:
        return GestionPermisosTab(
          repository: widget.repository,
          usuarios: _usuarios,
          onRefresh: _loadAllData,
        );
      default:
        return GestionAdministradoresTab(
          repository: widget.repository,
          fincas: _fincas,
          onRefresh: _loadAllData,
          onOpenModal: _openModal,
          onCloseModal: _closeModal,
        );
    }
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/gavac_colors.dart';
import '../../../../core/session/app_session.dart';
import '../../data/models/finca_model.dart';
import '../../data/services/admin_api_service.dart';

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

class GestionFincasAdminScreen extends StatefulWidget {
  const GestionFincasAdminScreen({super.key});

  @override
  State<GestionFincasAdminScreen> createState() =>
      _GestionFincasAdminScreenState();
}

class _GestionFincasAdminScreenState extends State<GestionFincasAdminScreen> {
  List<AdminFincaModel> _fincas = [];
  bool _cargando = true;
  String? _error;

  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _cargarFincas();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _cargarFincas() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final fincas = await AdminApiService.listarFincas();
      if (mounted) setState(() => _fincas = fincas);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _mostrarMensaje(String mensaje) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(mensaje, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
          backgroundColor: GavacColors.primary,
        ),
      );
    }
  }

  Future<void> _activarFinca(AdminFincaModel finca) async {
    try {
      await AdminApiService.activarFinca(finca.id);
      AppSession.farmId = finca.id;
      AppSession.farmName = finca.nombre;
      setState(() {});
      _mostrarMensaje('Ahora trabajas en ${finca.nombre}.');
    } catch (error) {
      _mostrarMensaje(error.toString());
    }
  }

  void _showFincaDialog({AdminFincaModel? fincaToEdit}) {
    final formKey = GlobalKey<FormState>();
    final nombreController = TextEditingController(
      text: fincaToEdit?.nombre ?? '',
    );
    final ubicacionController = TextEditingController(
      text: fincaToEdit?.ubicacion ?? '',
    );
    var guardando = false;

    showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => Localizations(
        locale: const Locale('es', 'CO'),
        delegates: const [
          _AlwaysMaterialLocalizationsDelegate(),
          DefaultWidgetsLocalizations.delegate,
        ],
        child: Material(
          type: MaterialType.transparency,
          child: StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(
                fincaToEdit == null ? 'Nueva Finca' : 'Editar Finca',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  color: GavacColors.primary,
                ),
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nombreController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre de la Finca *',
                        hintText: 'Ej. Hato San José',
                        prefixIcon: Icon(Icons.agriculture_outlined),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'El nombre es obligatorio'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: ubicacionController,
                      decoration: const InputDecoration(
                        labelText: 'Ubicación *',
                        hintText: 'Ej. Vereda El Silencio, Meta',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'La ubicación es obligatoria'
                          : null,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: guardando ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GavacColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: guardando
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => guardando = true);
                          try {
                            final nombre = nombreController.text.trim();
                            final ubicacion = ubicacionController.text.trim();
                            if (fincaToEdit == null) {
                              await AdminApiService.crearFinca(nombre, ubicacion);
                            } else {
                              await AdminApiService.editarFinca(
                                fincaToEdit.id,
                                nombre,
                                ubicacion,
                              );
                              if (fincaToEdit.id == AppSession.farmId) {
                                AppSession.farmName = nombre;
                              }
                            }
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                            _mostrarMensaje(
                              fincaToEdit == null
                                  ? 'Finca creada exitosamente'
                                  : 'Finca actualizada',
                            );
                            await _cargarFincas();
                          } catch (error) {
                            setDialogState(() => guardando = false);
                            _mostrarMensaje(error.toString());
                          }
                        },
                  child: Text(fincaToEdit == null ? 'Guardar Finca' : 'Actualizar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContenido(List<AdminFincaModel> fincas) {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center, style: GoogleFonts.plusJakartaSans()),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _cargarFincas,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }
    if (fincas.isEmpty) {
      return Center(
        child: Text(
          'Aún no hay fincas registradas.',
          style: GoogleFonts.plusJakartaSans(color: GavacColors.textMuted, fontSize: 14),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _cargarFincas,
      child: ListView.builder(
        itemCount: fincas.length,
        itemBuilder: (context, index) {
          final finca = fincas[index];
          final esActiva = finca.id == AppSession.farmId;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                backgroundColor: esActiva
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFF1F5F9),
                child: Icon(
                  Icons.agriculture,
                  color: esActiva ? GavacColors.primary : GavacColors.textMuted,
                ),
              ),
              title: Text(
                finca.nombre,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    'Ubicación: ${finca.ubicacion.isEmpty ? 'Sin ubicación' : finca.ubicacion}',
                    style: GoogleFonts.plusJakartaSans(color: GavacColors.textSecondary, fontSize: 13),
                  ),
                  if (esActiva) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Finca activa',
                        style: GoogleFonts.plusJakartaSans(
                          color: const Color(0xFF059669),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              trailing: Wrap(
                spacing: 4,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: Color(0xFF2563EB)),
                    onPressed: () => _showFincaDialog(fincaToEdit: finca),
                    tooltip: 'Editar Finca',
                  ),
                  IconButton(
                    icon: Icon(
                      esActiva
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: GavacColors.primary,
                    ),
                    onPressed: esActiva ? null : () => _activarFinca(finca),
                    tooltip: esActiva
                        ? 'Finca con la que trabajas'
                        : 'Trabajar en esta finca',
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchQuery.toLowerCase();
    final filteredFincas = _fincas
        .where(
          (f) =>
              f.nombre.toLowerCase().contains(query) ||
              f.ubicacion.toLowerCase().contains(query),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Gestión de Fincas',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
        ),
        backgroundColor: GavacColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Consultar fincas por nombre o ubicación...',
                      prefixIcon: const Icon(Icons.search, color: GavacColors.primary),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _showFincaDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Nueva Finca'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(child: _buildContenido(filteredFincas)),
          ],
        ),
      ),
    );
  }
}

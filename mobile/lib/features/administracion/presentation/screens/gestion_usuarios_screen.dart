import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/gavac_colors.dart';
import '../../../dueno/presentation/widgets/asignacion_fincas_tab.dart';
import '../../data/models/finca_model.dart';
import '../../data/models/usuario_model.dart';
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

class GestionUsuariosAdminScreen extends StatefulWidget {
  const GestionUsuariosAdminScreen({super.key});

  @override
  State<GestionUsuariosAdminScreen> createState() =>
      _GestionUsuariosAdminScreenState();
}

class _GestionUsuariosAdminScreenState
    extends State<GestionUsuariosAdminScreen> {
  List<AdminUsuarioModel> _usuarios = [];
  List<AdminFincaModel> _fincas = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final resultados = await Future.wait([
        AdminApiService.listarUsuarios(),
        AdminApiService.listarFincas(),
      ]);
      if (!mounted) return;
      setState(() {
        _usuarios = resultados[0] as List<AdminUsuarioModel>;
        _fincas = resultados[1] as List<AdminFincaModel>;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _mostrarMensaje(String mensaje, {Color? color}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(mensaje, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
          backgroundColor: color ?? GavacColors.primary,
        ),
      );
    }
  }

  void _reemplazarUsuario(AdminUsuarioModel actualizado) {
    setState(() {
      _usuarios = [
        for (final u in _usuarios) u.id == actualizado.id ? actualizado : u,
      ];
    });
  }

  String _nombreFinca(int? fincaId) {
    for (final finca in _fincas) {
      if (finca.id == fincaId) return finca.nombre;
    }
    return 'Sin finca';
  }

  void _showUsuarioDialog({AdminUsuarioModel? usuarioToEdit}) {
    if (_fincas.isEmpty) {
      showDialog<void>(
        context: context,
        useRootNavigator: false,
        builder: (context) => Localizations(
          locale: const Locale('es', 'CO'),
          delegates: const [
            _AlwaysMaterialLocalizationsDelegate(),
            DefaultWidgetsLocalizations.delegate,
          ],
          child: Material(
            type: MaterialType.transparency,
            child: AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text('Aviso', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
              content: Text(
                'No se puede registrar un usuario porque debe existir al menos una finca registrada previamente.',
                style: GoogleFonts.plusJakartaSans(),
              ),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GavacColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Entendido'),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    final esNuevo = usuarioToEdit == null;
    final formKey = GlobalKey<FormState>();
    final nombreController = TextEditingController(
      text: usuarioToEdit?.nombre ?? '',
    );
    final correoController = TextEditingController(
      text: usuarioToEdit?.correo ?? '',
    );
    final passwordController = TextEditingController();

    int? selectedFincaId = usuarioToEdit?.fincaId ?? _fincas.first.id;
    if (!_fincas.any((f) => f.id == selectedFincaId)) {
      selectedFincaId = _fincas.first.id;
    }
    String selectedRol = rolesAsignables.containsKey(usuarioToEdit?.rol)
        ? usuarioToEdit!.rol
        : rolesAsignables.keys.first;
    bool estadoActivo = usuarioToEdit?.activo ?? true;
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
                esNuevo ? 'Registrar Usuario' : 'Editar Usuario y Rol',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  color: GavacColors.primary,
                ),
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: nombreController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre completo *',
                          hintText: 'Ej. Juan Pérez',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'El nombre es obligatorio'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: correoController,
                        enabled: esNuevo,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Correo electrónico *',
                          hintText: 'juan@finca.com',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'El correo es obligatorio';
                          }
                          if (!v.contains('@')) return 'Ingrese un correo válido';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: passwordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: esNuevo
                              ? 'Contraseña inicial *'
                              : 'Nueva contraseña (opcional)',
                          helperText: 'Mínimo 8 caracteres',
                          prefixIcon: const Icon(Icons.lock_outline),
                        ),
                        validator: (v) {
                          final valor = v ?? '';
                          if (esNuevo && valor.isEmpty) {
                            return 'La contraseña es obligatoria';
                          }
                          if (valor.isNotEmpty && valor.length < 8) {
                            return 'Mínimo 8 caracteres';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      CustomSelectField<int>(
                        label: 'Finca Asignada *',
                        icon: Icons.agriculture_outlined,
                        value: selectedFincaId,
                        items: [
                          for (final f in _fincas)
                            DropdownMenuItem(value: f.id, child: Text(f.nombre)),
                        ],
                        onChanged: (val) =>
                            setDialogState(() => selectedFincaId = val),
                      ),
                      const SizedBox(height: 16),
                      CustomSelectField<String>(
                        label: 'Rol Asignado *',
                        icon: Icons.badge_outlined,
                        value: selectedRol,
                        items: [
                          for (final rol in rolesAsignables.entries)
                            DropdownMenuItem(
                              value: rol.key,
                              child: Text(rol.value),
                            ),
                        ],
                        onChanged: (val) {
                          if (val != null) setDialogState(() => selectedRol = val);
                        },
                      ),
                      if (!esNuevo) ...[
                        const SizedBox(height: 16),
                        SwitchListTile(
                          title: Text('Estado Activo', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                          value: estadoActivo,
                          activeThumbColor: GavacColors.primary,
                          onChanged: (val) =>
                              setDialogState(() => estadoActivo = val),
                        ),
                      ],
                    ],
                  ),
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
                          final password = passwordController.text;
                          try {
                            if (esNuevo) {
                              final creado = await AdminApiService.crearUsuario(
                                nombre: nombreController.text.trim(),
                                correo: correoController.text.trim(),
                                password: password,
                                rol: selectedRol,
                                fincaId: selectedFincaId!,
                              );
                              setState(() => _usuarios = [..._usuarios, creado]);
                            } else {
                              final actualizado =
                                  await AdminApiService.actualizarUsuario(
                                    usuarioToEdit.id,
                                    nombre: nombreController.text.trim(),
                                    rol: selectedRol,
                                    fincaId: selectedFincaId,
                                    activo: estadoActivo,
                                    password: password.isEmpty ? null : password,
                                  );
                              _reemplazarUsuario(actualizado);
                            }
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                            _mostrarMensaje(
                              esNuevo
                                  ? 'Usuario registrado exitosamente'
                                  : 'Cambios guardados',
                            );
                          } catch (error) {
                            setDialogState(() => guardando = false);
                            _mostrarMensaje(error.toString());
                          }
                        },
                  child: Text(esNuevo ? 'Registrar' : 'Guardar Cambios'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAsignarPermisosDialog(AdminUsuarioModel user) {
    final seleccion = user.permisos.toSet();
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
                'Asignar Permisos: ${user.nombre}',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  color: GavacColors.primary,
                ),
              ),
              content: SizedBox(
                width: 420,
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Rol actual: ',
                          style: GoogleFonts.plusJakartaSans(color: Colors.grey[600]),
                        ),
                        Chip(
                          label: Text(etiquetaRol(user.rol)),
                          backgroundColor: const Color(0xFFEFF6FF),
                          labelStyle: GoogleFonts.plusJakartaSans(
                            color: const Color(0xFF1E40AF),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Text(
                      'Módulos habilitados:',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: GavacColors.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'El usuario solo verá y podrá usar los módulos activados. '
                      'Administración es exclusiva del administrador.',
                      style: GoogleFonts.plusJakartaSans(fontSize: 12, color: GavacColors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    for (final modulo in modulosConPermiso.entries)
                      SwitchListTile(
                        title: Text(modulo.value, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                        value: seleccion.contains(modulo.key),
                        activeThumbColor: GavacColors.primary,
                        onChanged: (val) => setDialogState(() {
                          if (val) {
                            seleccion.add(modulo.key);
                          } else {
                            seleccion.remove(modulo.key);
                          }
                        }),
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
                          setDialogState(() => guardando = true);
                          try {
                            final actualizado =
                                await AdminApiService.actualizarUsuario(
                                  user.id,
                                  permisos: [
                                    for (final key in modulosConPermiso.keys)
                                      if (seleccion.contains(key)) key,
                                  ],
                                );
                            _reemplazarUsuario(actualizado);
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                            _mostrarMensaje(
                              'Permisos actualizados exitosamente',
                              color: Colors.green,
                            );
                          } catch (error) {
                            setDialogState(() => guardando = false);
                            _mostrarMensaje(error.toString());
                          }
                        },
                  child: const Text('Guardar Permisos'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _cambiarEstado(AdminUsuarioModel user, bool activo) async {
    try {
      final actualizado = await AdminApiService.actualizarUsuario(
        user.id,
        activo: activo,
      );
      _reemplazarUsuario(actualizado);
      _mostrarMensaje(activo ? 'Usuario activado' : 'Usuario desactivado');
    } catch (error) {
      _mostrarMensaje(error.toString());
    }
  }

  Widget _buildContenido() {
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
              onPressed: _cargarDatos,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }
    if (_usuarios.isEmpty) {
      return Center(
        child: Text(
          'Aún no hay veterinarios ni trabajadores registrados.',
          style: GoogleFonts.plusJakartaSans(color: GavacColors.textMuted, fontSize: 14),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _cargarDatos,
      child: ListView.builder(
        itemCount: _usuarios.length,
        itemBuilder: (context, index) {
          final user = _usuarios[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                backgroundColor: user.activo
                    ? const Color(0xFFEFF6FF)
                    : const Color(0xFFF1F5F9),
                child: Text(
                  user.nombre.isEmpty ? '?' : user.nombre[0].toUpperCase(),
                  style: TextStyle(
                    color: user.activo ? GavacColors.primary : GavacColors.textMuted,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(
                user.nombre,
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
                    'Correo: ${user.correo}',
                    style: GoogleFonts.plusJakartaSans(color: GavacColors.textSecondary, fontSize: 13),
                  ),
                  Text(
                    'Finca: ${_nombreFinca(user.fincaId)}',
                    style: GoogleFonts.plusJakartaSans(color: GavacColors.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Rol: ${etiquetaRol(user.rol)}',
                          style: GoogleFonts.plusJakartaSans(
                            color: const Color(0xFF1E40AF),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: user.activo
                              ? const Color(0xFFECFDF5)
                              : const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          user.activo ? 'Activo' : 'Inactivo',
                          style: GoogleFonts.plusJakartaSans(
                            color: user.activo
                                ? const Color(0xFF059669)
                                : const Color(0xFFDC2626),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              trailing: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.security, color: Color(0xFFD97706)),
                    onPressed: () => _showAsignarPermisosDialog(user),
                    tooltip: 'Asignar permisos por módulo',
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: Color(0xFF2563EB)),
                    onPressed: () => _showUsuarioDialog(usuarioToEdit: user),
                    tooltip: 'Editar rol y datos',
                  ),
                  Switch(
                    value: user.activo,
                    activeThumbColor: GavacColors.primary,
                    onChanged: (val) => _cambiarEstado(user, val),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Gestión de Usuarios y Roles',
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
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 12,
              children: [
                Text(
                  'Usuarios del Sistema',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: GavacColors.primary,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _cargando ? null : () => _showUsuarioDialog(),
                  icon: const Icon(Icons.person_add, size: 18),
                  label: const Text('Registrar Usuario'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(child: _buildContenido()),
          ],
        ),
      ),
    );
  }
}

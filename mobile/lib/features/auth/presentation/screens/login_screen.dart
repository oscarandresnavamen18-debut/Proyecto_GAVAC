import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/gavac_colors.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/app_session.dart';
import '../../data/services/auth_api_service.dart';
import '../widgets/captcha_widget.dart';

enum LoginUserType {
  admin('ADMIN', 'Administrador', Icons.admin_panel_settings_outlined),
  trabajadorCampo(
    'MAYORDOMO',
    'Trabajador de campo',
    Icons.agriculture_outlined,
  ),
  veterinario('VETERINARIO', 'Veterinario', Icons.medical_services_outlined);

  const LoginUserType(this.apiValue, this.label, this.icon);

  final String apiValue;
  final String label;
  final IconData icon;
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.repository = const AuthApiService()});

  final AuthRepository repository;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  LoginUserType? _userType;
  String? _captchaToken;
  VoidCallback? _resetCaptcha;

  @override
  void initState() {
    super.initState();
    _loadSavedEmail();
  }

  Future<void> _loadSavedEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedEmail = prefs.getString('gavac_saved_email');
      if (savedEmail != null && savedEmail.isNotEmpty && mounted) {
        setState(() {
          _emailController.text = savedEmail;
        });
      }
    } catch (_) {}
  }

  static const String welcomeTitle = 'Bienvenido a GAVAC';
  static const String welcomeSubtitle =
      'Ingresa tus datos para acceder al sistema de gestión ganadera.';
  static const String userTypeLabel = 'Tipo de Usuario';
  static const String userTypeHint = 'Selecciona tu rol en la finca';
  static const String emailLabel = 'Correo Electrónico';
  static const String emailHint = 'correo@ejemplo.com';
  static const String passwordLabel = 'Contraseña';
  static const String passwordHint = '••••••••';
  static const String buttonText = 'Entrar al Sistema';
  static const String registerText = '¿No tienes cuenta? Regístrate aquí';

  bool get _isDarkMode => Theme.of(context).brightness == Brightness.dark;
  Color get _formBackground =>
      _isDarkMode ? const Color(0xFF0F172A) : Colors.white;
  Color get _formText =>
      _isDarkMode ? const Color(0xFFF1F5F9) : GavacColors.textPrimary;
  Color get _mutedText =>
      _isDarkMode ? const Color(0xFFCBD5E1) : GavacColors.textSecondary;
  Color get _fieldBackground =>
      _isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    if (kIsWeb && _captchaToken == null) {
      _showMessage('Completa la verificación de seguridad reCAPTCHA.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final email = _emailController.text.trim().replaceAll(' ', '');
      final result = await widget.repository.login(
        email: email,
        password: _passwordController.text,
        role: _userType!.apiValue,
        captchaToken: kIsWeb ? _captchaToken : null,
      );
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('gavac_saved_email', email);
      } catch (_) {}
      await AppSession.saveSession(result.accessToken);
      AppSession.role = result.role ?? _userType!.apiValue;
      try {
        await AppSession.loadProfile();
      } catch (error) {
        debugPrint('No se pudo cargar el perfil: $error');
      }
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.dashboard);
    } on ApiException catch (error) {
      if (!mounted) return;
      _resetCaptcha?.call();
      _showMessage(switch (error.statusCode) {
        0 => 'No se pudo conectar con el servidor. Revisa tu conexión a internet.',
        401 => 'Correo o contraseña incorrectos.',
        403 =>
          'Esta cuenta no está registrada como ${_userType!.label.toLowerCase()}.',
        _ => 'No se pudo iniciar sesión. Inténtalo de nuevo.',
      });
    } on FormatException {
      if (mounted) {
        _showMessage('El servidor respondió con un formato de datos no válido.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
        backgroundColor: GavacColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildCaptcha() => CaptchaWidget(
    onToken: (token) => setState(() => _captchaToken = token),
    onResetReady: (reset) => _resetCaptcha = reset,
  );

  Future<void> _showPasswordResetDialog() async {
    final emailController = TextEditingController(
      text: _emailController.text.trim(),
    );
    final codeController = TextEditingController();
    final passwordController = TextEditingController();
    var codeSent = false;
    var busy = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Restablecer contraseña',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: GavacColors.primary),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo principal o alternativo',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                if (codeSent) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    decoration: const InputDecoration(
                      labelText: 'Código de 8 dígitos',
                      prefixIcon: Icon(Icons.verified_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Nueva contraseña (mín. 10 caracteres)',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: GavacColors.primary),
              onPressed: busy
                  ? null
                  : () async {
                      if (emailController.text.trim().isEmpty) return;
                      if (codeSent &&
                          (codeController.text.length != 8 ||
                              passwordController.text.length < 10)) {
                        _showMessage(
                          'Ingresa el código de 8 dígitos y una contraseña de al menos 10 caracteres.',
                        );
                        return;
                      }
                      setDialogState(() => busy = true);
                      final email = emailController.text.trim();
                      try {
                        if (codeSent) {
                          await widget.repository.confirmPasswordReset(
                            email: email,
                            code: codeController.text.trim(),
                            newPassword: passwordController.text,
                          );
                          if (!context.mounted) return;
                          Navigator.pop(dialogContext);
                          _showMessage(
                            'Contraseña restablecida. Ya puedes ingresar.',
                          );
                        } else {
                          await widget.repository.requestPasswordReset(email);
                          if (!context.mounted) return;
                          setDialogState(() => codeSent = true);
                          _showMessage(
                            'Código enviado al correo electrónico ingresado.',
                          );
                        }
                      } on ApiException catch (error) {
                        if (context.mounted) {
                          _showMessage(
                            error.statusCode == 0
                                ? 'No se pudo conectar con el servidor.'
                                : 'Código o datos incorrectos. Revisa e intenta nuevamente.',
                          );
                        }
                      } finally {
                        if (context.mounted) setDialogState(() => busy = false);
                      }
                    },
              child: Text(codeSent ? 'Confirmar Nueva Contraseña' : 'Enviar Código'),
            ),
          ],
        ),
      ),
    );
    emailController.dispose();
    codeController.dispose();
    passwordController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 768;

    return Scaffold(
      body: isDesktop ? _buildDesktopLayout() : _buildMobileLayout(),
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        // LADO IZQUIERDO - Imagen de marca Nelore (imagenLoginNuevo.jpg)
        Expanded(
          flex: 1,
          child: Container(
            color: const Color(0xFF1A3A32),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/imagenes/imagenLoginNuevo.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox(),
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.2),
                          Colors.black.withValues(alpha: 0.6),
                        ],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(48.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/imagenes/imagenLogoNuevo.png',
                          height: 110,
                          errorBuilder: (context, error, stackTrace) => Text(
                            'GAVAC',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 64,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Control inteligente y sencillo\npara el campo ganadero.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // LADO DERECHO - Formulario de Login
        Expanded(
          flex: 1,
          child: Container(
            color: _formBackground,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 64,
                  vertical: 48,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        welcomeTitle,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: _isDarkMode
                              ? const Color(0xFFB7D8CC)
                              : GavacColors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        welcomeSubtitle,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          color: _mutedText,
                        ),
                      ),
                      const SizedBox(height: 36),

                      _buildUserTypeField(),
                      const SizedBox(height: 20),

                      _buildTextField(
                        label: emailLabel,
                        hint: emailHint,
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: Icons.email_outlined,
                      ),
                      const SizedBox(height: 20),

                      _buildPasswordField(),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _isLoading
                              ? null
                              : _showPasswordResetDialog,
                          child: Text(
                            '¿Olvidaste tu contraseña?',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: GavacColors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (kIsWeb) ...[
                        _buildCaptcha(),
                        const SizedBox(height: 20),
                      ],

                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: GavacColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Text(
                                  buttonText,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      Center(
                        child: TextButton(
                          onPressed: () {
                            Navigator.pushNamed(context, AppRoutes.register);
                          },
                          child: Text(
                            registerText,
                            style: GoogleFonts.plusJakartaSans(
                              color: GavacColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Center(
                child: Image.asset(
                  'assets/imagenes/imagenLogoNuevo.png',
                  height: 80,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: GavacColors.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: Text(
                        'G',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                welcomeTitle,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: _isDarkMode
                      ? const Color(0xFFB7D8CC)
                      : GavacColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                welcomeSubtitle,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  color: _mutedText,
                ),
              ),
              const SizedBox(height: 32),

              _buildUserTypeField(),
              const SizedBox(height: 20),

              _buildTextField(
                label: emailLabel,
                hint: emailHint,
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.email_outlined,
              ),
              const SizedBox(height: 20),

              _buildPasswordField(),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _isLoading ? null : _showPasswordResetDialog,
                  child: Text(
                    '¿Olvidaste tu contraseña?',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (kIsWeb) ...[_buildCaptcha(), const SizedBox(height: 20)],

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GavacColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Text(
                          buttonText,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 20),

              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.pushNamed(context, AppRoutes.register);
                  },
                  child: Text(
                    registerText,
                    style: GoogleFonts.plusJakartaSans(
                      color: GavacColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserTypeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          userTypeLabel,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _formText,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<LoginUserType>(
          key: const Key('login_user_type'),
          initialValue: _userType,
          isExpanded: true,
          dropdownColor: _formBackground,
          style: GoogleFonts.plusJakartaSans(color: _formText, fontSize: 15, fontWeight: FontWeight.w600),
          hint: Text(userTypeHint, style: GoogleFonts.plusJakartaSans(color: _mutedText, fontSize: 14)),
          decoration: InputDecoration(
            prefixIcon: Icon(
              _userType?.icon ?? Icons.badge_outlined,
              color: GavacColors.primary,
            ),
            filled: true,
            fillColor: _fieldBackground,
          ),
          items: [
            for (final type in LoginUserType.values)
              DropdownMenuItem(value: type, child: Text(type.label)),
          ],
          onChanged: _isLoading
              ? null
              : (value) => setState(() => _userType = value),
          validator: (value) =>
              value == null ? 'Selecciona el tipo de usuario' : null,
        ),
      ],
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required TextInputType keyboardType,
    required IconData prefixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _formText,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          style: GoogleFonts.plusJakartaSans(color: _formText, fontSize: 15),
          cursorColor: GavacColors.primary,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.plusJakartaSans(color: _mutedText, fontSize: 14),
            prefixIcon: Icon(prefixIcon, color: GavacColors.primary),
            filled: true,
            fillColor: _fieldBackground,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Este campo es obligatorio';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          passwordLabel,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _formText,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          style: GoogleFonts.plusJakartaSans(color: _formText, fontSize: 15),
          cursorColor: GavacColors.primary,
          decoration: InputDecoration(
            hintText: passwordHint,
            hintStyle: GoogleFonts.plusJakartaSans(color: _mutedText, fontSize: 14),
            prefixIcon: const Icon(Icons.lock_outline, color: GavacColors.primary),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: _mutedText,
              ),
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
            ),
            filled: true,
            fillColor: _fieldBackground,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Este campo es obligatorio';
            }
            if (value.length < 6) {
              return 'Mínimo 6 caracteres';
            }
            return null;
          },
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gestion_ganadera/core/network/api_client.dart';
import 'package:gestion_ganadera/core/session/app_session.dart';
import 'package:gestion_ganadera/features/auth/data/services/auth_api_service.dart';
import 'package:gestion_ganadera/features/auth/presentation/screens/login_screen.dart';

class _FakeAuthRepository implements AuthRepository {
  ApiException? loginError;
  final logins = <String>[];

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
    String? role,
    String? captchaToken,
  }) async {
    logins.add(email);
    if (loginError != null) throw loginError!;
    return const AuthResult(accessToken: 'token-de-prueba', role: 'ADMIN');
  }

  @override
  Future<AuthResult> register({
    required String nombre,
    required String email,
    required String password,
    required String role,
    int? farmId,
  }) => throw UnimplementedError();

  @override
  Future<List<Map<String, dynamic>>> listPublicFarms() async => [];

  @override
  Future<void> requestPasswordReset(String email) async {}

  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {}

  @override
  Future<AlternateEmailStatus> alternateEmailStatus() async =>
      const AlternateEmailStatus();

  @override
  Future<void> requestAlternateEmail(String email) async {}

  @override
  Future<AlternateEmailStatus> confirmAlternateEmail(String code) async =>
      const AlternateEmailStatus();
}

Future<void> _fillAndSubmit(WidgetTester tester) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, 'correo@ejemplo.com'),
    'admin@finca.com',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, '••••••••'),
    'Clave12345',
  );
  await tester.tap(find.text('Entrar al Sistema'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(AppSession.clear);

  Future<void> pumpLogin(WidgetTester tester, AuthRepository repository) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],
        home: LoginScreen(repository: repository),
        routes: {'/dashboard': (_) => const Text('Dashboard de prueba')},
      ),
    );
  }

  testWidgets('logs in and opens the dashboard', (tester) async {
    final repository = _FakeAuthRepository();
    await pumpLogin(tester, repository);

    await _fillAndSubmit(tester);

    expect(repository.logins, ['admin@finca.com']);
    expect(AppSession.accessToken, 'token-de-prueba');
    expect(find.text('Dashboard de prueba'), findsOneWidget);
  });

  testWidgets('shows error message when credentials are invalid', (
    tester,
  ) async {
    final repository = _FakeAuthRepository()
      ..loginError = const ApiException(401, 'Credenciales inválidas');
    await pumpLogin(tester, repository);

    await _fillAndSubmit(tester);

    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
  });
}



import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ganadera/core/network/api_client.dart';
import 'package:gestion_ganadera/core/offline_auth/offline_auth_service.dart';
import 'package:gestion_ganadera/core/session/app_session.dart';
import 'package:gestion_ganadera/features/auth/data/services/auth_api_service.dart';
import 'package:gestion_ganadera/features/auth/presentation/screens/login_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ToggleNetworkAuthRepository extends AuthApiService {
  _ToggleNetworkAuthRepository({required this.online});

  bool online;

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
    String? role,
    String? captchaToken,
  }) async {
    if (!online) {
      throw const ApiException(0, 'Sin conexión a internet');
    }
    return const AuthResult(
      accessToken: 'token_online_demo_123',
      role: 'ADMIN',
    );
  }
}

void main() {
  testWidgets(
    'Permite ingresar y salir 6 veces seguidas en modo offline tras enrolamiento online',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      await AppSession.clear();

      final repo = _ToggleNetworkAuthRepository(online: true);
      final offlineService = OfflineAuthService();

      await offlineService.enrollAfterOnlineLogin(
        email: 'ganadero@finca.com',
        password: 'Password123!',
        accessToken: 'token_online_demo_123',
        userName: 'Ganadero Prueba',
        farmName: 'Hacienda La Primavera',
        role: 'ADMIN',
        farmId: 1,
        permissions: const ['animales', 'produccion', 'sanidad'],
      );

      repo.online = false;

      for (var ciclo = 1; ciclo <= 6; ciclo++) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey('login_cycle_$ciclo'),
            home: LoginScreen(
              repository: repo,
              offlineAuthService: offlineService,
            ),
            onGenerateRoute: (settings) {
              if (settings.name == '/dashboard') {
                return MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    body: Column(
                      children: [
                        Text('DASHBOARD_CICLO_$ciclo'),
                        Text('OFFLINE_${AppSession.isOfflineSession}'),
                        Text('USER_${AppSession.userName}'),
                      ],
                    ),
                  ),
                );
              }
              return null;
            },
          ),
        );
        await tester.pumpAndSettle();

        final textFields = find.byType(TextFormField);
        await tester.enterText(textFields.first, 'ganadero@finca.com');
        await tester.enterText(textFields.last, 'Password123!');
        await tester.pump();

        await tester.tap(find.text('Entrar al Sistema'));
        await tester.pumpAndSettle();

        expect(find.text('DASHBOARD_CICLO_$ciclo'), findsOneWidget);
        expect(find.text('OFFLINE_true'), findsOneWidget);
        expect(find.text('USER_Ganadero Prueba'), findsOneWidget);

        await AppSession.clear();
        expect(AppSession.accessToken, isNull);
        expect(AppSession.isOfflineSession, isFalse);
      }
    },
  );
}

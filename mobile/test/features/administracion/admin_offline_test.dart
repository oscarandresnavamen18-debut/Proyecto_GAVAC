import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ganadera/core/database/local_sync_queue_store.dart';
import 'package:gestion_ganadera/core/session/app_session.dart';
import 'package:gestion_ganadera/features/administracion/data/services/admin_api_service.dart';
import 'package:gestion_ganadera/features/administracion/presentation/screens/administracion_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSession.clear();
  });

  tearDown(() async {
    await AppSession.clear();
  });

  test('reads cached fincas and usuarios when offline session is active', () async {
    SharedPreferences.setMockInitialValues({
      'gavac_cache_admin_fincas_v1': jsonEncode([
        {'id': 10, 'name': 'Finca El Roble', 'location': 'Rionegro'},
      ]),
      'gavac_cache_admin_usuarios_v1': jsonEncode([
        {
          'id': 20,
          'full_name': 'Ana Perez',
          'email': 'ana@example.com',
          'farm_id': 10,
          'role': 'VETERINARIO',
          'is_active': true,
          'permissions': ['sanidad'],
        },
      ]),
    });

    await AppSession.restoreFromOfflineRecord(
      token: 'offline-token',
      userName: 'Admin',
      farmName: 'Finca El Roble',
      role: 'ADMIN',
      farmId: 10,
      permissions: const ['sanidad'],
      email: 'admin@example.com',
    );

    final fincas = await AdminApiService.listarFincas();
    final usuarios = await AdminApiService.listarUsuarios();

    expect(fincas.length, 1);
    expect(fincas.first.nombre, 'Finca El Roble');
    expect(fincas.first.ubicacion, 'Rionegro');

    expect(usuarios.length, 1);
    expect(usuarios.first.nombre, 'Ana Perez');
    expect(usuarios.first.rol, 'VETERINARIO');
  });

  test('enqueues finca and usuario creations in local queue when offline', () async {
    await AppSession.restoreFromOfflineRecord(
      token: 'offline-token',
      userName: 'Admin',
      farmName: 'Finca Base',
      role: 'ADMIN',
      farmId: 1,
      permissions: const [],
      email: 'admin@example.com',
    );

    const queueStore = LocalSyncQueueStore();
    expect(await queueStore.getAll(), isEmpty);

    final finca = await AdminApiService.crearFinca('La Pradera', 'Yarumal');
    final usuario = await AdminApiService.crearUsuario(
      nombre: 'Carlos Ruiz',
      correo: 'carlos@example.com',
      password: 'secret123',
      rol: 'MAYORDOMO',
      fincaId: 1,
    );

    expect(finca.nombre, 'La Pradera');
    expect(usuario.nombre, 'Carlos Ruiz');

    final pending = await queueStore.getAll();
    expect(pending.length, 2);
    expect(pending.every((item) => item.module == 'administracion'), isTrue);
    expect(pending.every((item) => item.method == 'POST'), isTrue);

    final cachedFincas = await AdminApiService.listarFincas();
    final cachedUsuarios = await AdminApiService.listarUsuarios();
    expect(cachedFincas.any((f) => f.nombre == 'La Pradera'), isTrue);
    expect(cachedUsuarios.any((u) => u.nombre == 'Carlos Ruiz'), isTrue);
  });

  testWidgets('AdministracionScreen renders cached data in offline session', (tester) async {
    SharedPreferences.setMockInitialValues({
      'gavac_cache_admin_fincas_v1': jsonEncode([
        {'id': 5, 'name': 'Villa Maria', 'location': 'Santa Rosa'},
      ]),
      'gavac_cache_admin_usuarios_v1': jsonEncode([
        {
          'id': 6,
          'full_name': 'Luis Gomez',
          'email': 'luis@example.com',
          'farm_id': 5,
          'role': 'MAYORDOMO',
          'is_active': true,
          'permissions': ['produccion'],
        },
      ]),
    });

    await AppSession.restoreFromOfflineRecord(
      token: 'offline-token',
      userName: 'Admin',
      farmName: 'Villa Maria',
      role: 'ADMIN',
      farmId: 5,
      permissions: const ['produccion'],
      email: 'admin@example.com',
    );

    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AdministracionScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Villa Maria'), findsOneWidget);
    expect(find.text('Santa Rosa'), findsOneWidget);
    expect(find.textContaining('Luis Gomez'), findsOneWidget);
  });
}

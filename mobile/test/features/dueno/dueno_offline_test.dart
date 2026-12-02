import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ganadera/core/database/local_sync_queue_store.dart';
import 'package:gestion_ganadera/core/session/app_session.dart';
import 'package:gestion_ganadera/features/dueno/data/services/dueno_api_service.dart';
import 'package:gestion_ganadera/features/dueno/presentation/screens/dueno_screen.dart';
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

  test('reads cached summary, admins, fincas and usuarios when offline', () async {
    SharedPreferences.setMockInitialValues({
      'gavac_cache_dueno_summary_v1': jsonEncode({
        'total_fincas': 2,
        'total_administradores': 1,
        'total_usuarios': 3,
        'fincas_asignadas': 2,
      }),
      'gavac_cache_dueno_admins_v1': jsonEncode([
        {
          'id': 11,
          'email': 'admin.dueno@example.com',
          'full_name': 'Sofia Castro',
          'is_active': true,
          'farm_ids': [1],
          'farm_names': ['Hacienda Norte'],
          'module_permissions': ['animales', 'produccion'],
        },
      ]),
      'gavac_cache_dueno_fincas_v1': jsonEncode([
        {
          'id': 1,
          'name': 'Hacienda Norte',
          'location': 'Entrerrios',
          'owner_id': 99,
          'is_active': true,
          'assigned_admins': [11],
          'assigned_users': [21],
        },
      ]),
      'gavac_cache_dueno_usuarios_v1': jsonEncode([
        {
          'id': 21,
          'email': 'trabajador@example.com',
          'full_name': 'Pedro Diaz',
          'role': 'TRABAJADOR',
          'is_active': true,
          'farm_ids': [1],
          'farm_names': ['Hacienda Norte'],
          'permissions': ['animales'],
        },
      ]),
    });

    await AppSession.restoreFromOfflineRecord(
      token: 'dueno-offline-token',
      userName: 'Dueno Test',
      farmName: 'Hacienda Norte',
      role: 'DUENO',
      farmId: 1,
      permissions: const ['animales', 'produccion'],
      email: 'dueno@example.com',
    );

    const service = DuenoApiService();
    final summary = await service.getSummary();
    final admins = await service.listAdministradores();
    final fincas = await service.listFincas();
    final usuarios = await service.listUsuarios();

    expect(summary.totalFincas, 2);
    expect(admins.length, 1);
    expect(admins.first.fullName, 'Sofia Castro');
    expect(fincas.length, 1);
    expect(fincas.first.name, 'Hacienda Norte');
    expect(usuarios.length, 1);
    expect(usuarios.first.fullName, 'Pedro Diaz');
  });

  test('enqueues owner writes and farm assignments when offline', () async {
    await AppSession.restoreFromOfflineRecord(
      token: 'dueno-offline-token',
      userName: 'Dueno Test',
      farmName: 'Hacienda Norte',
      role: 'DUENO',
      farmId: 1,
      permissions: const [],
      email: 'dueno@example.com',
    );

    const service = DuenoApiService();
    const queueStore = LocalSyncQueueStore();

    final createdFinca = await service.createFinca(
      name: 'Finca El Porvenir',
      location: 'San Pedro',
    );
    await service.asignarFinca(userId: 21, farmId: 1);

    expect(createdFinca.name, 'Finca El Porvenir');

    final queued = await queueStore.getAll();
    expect(queued.length, 2);
    expect(queued.every((item) => item.module == 'dueno'), isTrue);
    expect(queued.every((item) => item.method == 'POST'), isTrue);

    final cachedFincas = await service.listFincas();
    expect(cachedFincas.any((f) => f.name == 'Finca El Porvenir'), isTrue);
  });

  testWidgets('DuenoScreen renders cached finca and usuario in offline session', (tester) async {
    SharedPreferences.setMockInitialValues({
      'gavac_cache_dueno_summary_v1': jsonEncode({
        'total_fincas': 1,
        'total_administradores': 0,
        'total_usuarios': 1,
        'fincas_asignadas': 1,
      }),
      'gavac_cache_dueno_fincas_v1': jsonEncode([
        {
          'id': 7,
          'name': 'Finca La Cumbre',
          'location': 'Belmira',
          'owner_id': 99,
          'is_active': true,
          'assigned_admins': [],
          'assigned_users': [30],
        },
      ]),
      'gavac_cache_dueno_usuarios_v1': jsonEncode([
        {
          'id': 30,
          'email': 'maria@example.com',
          'full_name': 'Maria Lopez',
          'role': 'MAYORDOMO',
          'is_active': true,
          'farm_ids': [7],
          'farm_names': ['Finca La Cumbre'],
          'permissions': ['produccion'],
        },
      ]),
    });

    await AppSession.restoreFromOfflineRecord(
      token: 'dueno-offline-token',
      userName: 'Dueno Test',
      farmName: 'Finca La Cumbre',
      role: 'DUENO',
      farmId: 7,
      permissions: const ['produccion'],
      email: 'dueno@example.com',
    );

    tester.view.physicalSize = const Size(1440, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DuenoScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Finca La Cumbre'), findsWidgets);
    expect(find.text('Finca La Cumbre'), findsWidgets);
  });
}

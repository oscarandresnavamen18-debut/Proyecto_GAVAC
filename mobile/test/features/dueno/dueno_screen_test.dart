import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ganadera/features/dueno/data/models/dueno_models.dart';
import 'package:gestion_ganadera/features/dueno/data/services/dueno_api_service.dart';
import 'package:gestion_ganadera/features/dueno/presentation/screens/dueno_screen.dart';
import 'package:material_ui/material_ui.dart';

class _FakeDuenoRepository implements DuenoRepository {
  @override
  Future<DuenoSummary> getSummary() async {
    throw UnimplementedError();
  }

  @override
  Future<List<AdministradorModel>> listAdministradores() async => const [];

  @override
  Future<AdministradorModel> createAdministrador({
    required String fullName,
    required String email,
    required String password,
    required List<int> farmIds,
    required List<String> permissions,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<AdministradorModel> updateAdministrador({
    required int id,
    String? fullName,
    String? email,
    bool? isActive,
    List<int>? farmIds,
    List<String>? permissions,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<List<FincaDuenoModel>> listFincas() async => const [];

  @override
  Future<FincaDuenoModel> createFinca({
    required String name,
    required String location,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<FincaDuenoModel> updateFinca({
    required int id,
    String? name,
    String? location,
    bool? isActive,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<List<UsuarioDuenoModel>> listUsuarios() async => const [];

  @override
  Future<UsuarioDuenoModel> createUsuario({
    required String fullName,
    required String email,
    required String password,
    required String role,
    required List<int> farmIds,
    required List<String> permissions,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<UsuarioDuenoModel> updateUsuario({
    required int id,
    String? fullName,
    String? email,
    String? role,
    bool? isActive,
    List<int>? farmIds,
    List<String>? permissions,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> asignarFinca({
    required int userId,
    required int farmId,
  }) async {}

  @override
  Future<void> retirarFinca({
    required int userId,
    required int farmId,
  }) async {}
}

void main() {
  testWidgets(
    'DuenoScreen abre el Drawer operativo con acceso a ganado, potreros e inventario',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: DuenoScreen(repository: _FakeDuenoRepository()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Módulo Dueño / Ganadero'), findsOneWidget);

      await tester.tap(find.byTooltip('Menú de operación e inventario'));
      await tester.pumpAndSettle();

      expect(find.text('Operación en Campo'), findsOneWidget);
      expect(find.text('Ganado y Lotes'), findsOneWidget);
      expect(find.text('Potreros y Movimientos'), findsOneWidget);
      expect(find.text('Inventario e Insumos'), findsOneWidget);
    },
  );
}
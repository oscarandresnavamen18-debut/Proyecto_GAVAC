import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ganadera/core/sync/sync_engine.dart';
import 'package:gestion_ganadera/features/animales/data/services/potreros_api_service.dart';
import 'package:gestion_ganadera/features/animales/presentation/screens/potreros_screen.dart';
import 'package:material_ui/material_ui.dart';

class _FakePotrerosRepository implements PotrerosRepository {
  _FakePotrerosRepository(this._potreros);

  final List<Potrero> _potreros;
  int updatedCount = 0;

  @override
  Future<List<Potrero>> listPotreros({bool incluirInactivos = false}) async {
    return List<Potrero>.from(_potreros);
  }

  @override
  Future<PotreroSaveResult> crearPotrero({
    required String nombre,
    String? descripcion,
    double? areaHectareas,
  }) async {
    final created = Potrero(
      id: _potreros.length + 1,
      nombre: nombre,
      descripcion: descripcion,
      areaHectareas: areaHectareas,
    );
    _potreros.add(created);
    return PotreroSaveResult(potrero: created, queuedOffline: false);
  }

  @override
  Future<PotreroSaveResult> actualizarPotrero(
    int id, {
    String? nombre,
    String? descripcion,
    double? areaHectareas,
    bool? activo,
  }) async {
    updatedCount += 1;
    final idx = _potreros.indexWhere((p) => p.id == id);
    final current = idx >= 0
        ? _potreros[idx]
        : Potrero(id: id, nombre: nombre ?? 'Potrero');
    final next = Potrero(
      id: current.id,
      nombre: nombre ?? current.nombre,
      descripcion: descripcion ?? current.descripcion,
      areaHectareas: areaHectareas ?? current.areaHectareas,
      activo: activo ?? current.activo,
      animales: current.animales,
      isPendingSync: current.isPendingSync,
    );
    if (idx >= 0) {
      _potreros[idx] = next;
    }
    return PotreroSaveResult(potrero: next, queuedOffline: false);
  }

  @override
  Future<MovimientoCreateResult> moverAnimales({
    required List<int> animalIds,
    required int? destinoId,
    required DateTime fecha,
    String? notas,
  }) async {
    return const MovimientoCreateResult(
      movimientos: <MovimientoPotrero>[],
      queuedOffline: false,
    );
  }

  @override
  Future<List<MovimientoPotrero>> listMovimientos({int? animalId}) async {
    return const <MovimientoPotrero>[];
  }

  @override
  Future<SalidaCreateResult> registrarSalida({
    required int animalId,
    required String tipo,
    required DateTime fecha,
    double? precio,
    String? comprador,
    String? causa,
    String? notas,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<List<SalidaAnimal>> listSalidas() async {
    return const <SalidaAnimal>[];
  }

  @override
  Future<SalidaDeleteResult> anularSalida(int id) async {
    return const SalidaDeleteResult(queuedOffline: false);
  }

  @override
  Future<int> pendingQueueCount() async => 0;

  @override
  Future<SyncBatchSummary> syncPending() async {
    return const SyncBatchSummary(
      syncedCount: 0,
      failedCount: 0,
      stoppedOffline: false,
    );
  }
}

void main() {
  testWidgets(
    'renderiza potreros y permite editar un potrero mediante el repositorio',
    (tester) async {
      final repo = _FakePotrerosRepository([
        const Potrero(
          id: 1,
          nombre: 'El Mirador',
          descripcion: 'Pasto estrella',
          areaHectareas: 12.5,
          animales: 8,
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          home: PotrerosScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('El Mirador'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();

      expect(find.text('Editar potrero'), findsOneWidget);
        expect(find.byIcon(Icons.mic_none_rounded_rounded_rounded_rounded_rounded_rounded_rounded_rounded), findsNWidgets(3));

      final nameField = find.widgetWithText(TextFormField, 'Nombre *');
      await tester.enterText(nameField, 'Potrero Norte');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(repo.updatedCount, 1);
      expect(find.text('Potrero Norte'), findsOneWidget);
    },
  );
}

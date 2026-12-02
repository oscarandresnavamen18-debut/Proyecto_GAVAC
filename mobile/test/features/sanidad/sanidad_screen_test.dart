import 'package:gestion_ganadera/core/sync/sync_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ganadera/core/network/api_client.dart';
import 'package:gestion_ganadera/features/sanidad/data/services/health_api_service.dart';
import 'package:gestion_ganadera/features/sanidad/presentation/screens/sanidad_screen.dart';

class _FakeHealthRepository implements HealthRepository {
  Object? loadFailure;
  _FakeHealthRepository({
    List<AnimalOption>? animals,
    List<HealthRecord> records = const [],
  })  : _animals = List<AnimalOption>.of(
          animals ??
              [
                AnimalOption.fromJson({
                  'id': 1,
                  'tag_id': 'VACA-1',
                  'gender': 'HEMBRA',
                }),
                AnimalOption.fromJson({
                  'id': 2,
                  'tag_id': 'TORO-1',
                  'gender': 'MACHO',
                }),
              ],
        ),
        _records = List<HealthRecord>.of(records);

  final List<AnimalOption> _animals;
  final List<HealthRecord> _records;
  final List<Map<String, dynamic>> created = [];

  @override
  Future<List<AnimalOption>> listAnimals() async {
    if (loadFailure != null) throw loadFailure!;
    return _animals;
  }

  @override
  Future<List<HealthRecord>> listRecords() async {
    if (loadFailure != null) throw loadFailure!;
    return _records;
  }

  @override
  Future<HealthCreateResult> createRecord({
    required int animalId,
    required String animalTag,
    String? animalName,
    required String recordType,
    required String diagnosis,
    required DateTime recordedAt,
    String? treatment,
    String? dose,
    String? veterinarian,
    DateTime? nextCheckAt,
    String? notes,
  }) async {
    created.add({
      'animalId': animalId,
      'recordType': recordType,
      'diagnosis': diagnosis,
    });
    final createdRecord = HealthRecord(
      id: 99,
      animalId: animalId,
      animalTag: animalTag,
      animalName: animalName,
      recordType: recordType,
      diagnosis: diagnosis,
      treatment: treatment,
      dose: dose,
      veterinarian: veterinarian,
      recordedAt: recordedAt,
      nextCheckAt: nextCheckAt,
      notes: notes,
      status: recordType == 'VACUNA' ? 'VIGENTE' : 'EN_TRATAMIENTO',
    );
    _records.insert(0, createdRecord);
    return HealthCreateResult(record: createdRecord, queuedOffline: false);
  }

  @override
  Future<HealthDeleteResult> deleteRecord(int id) async {
    _records.removeWhere((r) => r.id == id);
    return const HealthDeleteResult(queuedOffline: false);
  }

  @override
  Future<int> pendingQueueCount() async => 0;

  @override
  Future<SyncBatchSummary> syncPending() async => const SyncBatchSummary(
        syncedCount: 0,
        failedCount: 0,
        stoppedOffline: false,
      );
}

HealthRecord _vaccine(int animalId, String status) => HealthRecord(
      id: animalId * 10 + status.length,
      animalId: animalId,
      animalTag: 'VACA-$animalId',
      recordType: 'VACUNA',
      diagnosis: 'Aftosa $animalId',
      recordedAt: DateTime(2026, 10, 1),
      status: status,
    );

void main() {
  testWidgets('health screen renders at mobile and desktop widths', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(390, 844), const Size(1440, 900)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MaterialApp(home: SanidadScreen(repository: _FakeHealthRepository())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Control y Sanidad Ganadera'), findsOneWidget);
      expect(find.text('Historial Sanitario del Ganado'), findsOneWidget);
      expect(
        find.text('No hay registros sanitarios disponibles'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('health records load from the repository with KPIs', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _FakeHealthRepository(
      records: [_vaccine(1, 'VIGENTE'), _vaccine(2, 'VENCIDO')],
    );
    await tester.pumpWidget(
      MaterialApp(home: SanidadScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aftosa 1'), findsOneWidget);
    expect(find.text('Vencido'), findsOneWidget);
    // 1 animal con vacuna vigente de 2 animales registrados.
    expect(find.text('50%'), findsOneWidget);
  });

  testWidgets('registering a vaccine persists it through the repository', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _FakeHealthRepository();
    await tester.pumpWidget(
      MaterialApp(home: SanidadScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Registrar Vacuna'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre de Vacuna *'),
      'Brucelosis',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Dosis (ml) *'),
      '2 ml',
    );
    await tester.tap(find.text('Guardar Vacuna'));
    await tester.pumpAndSettle();

    expect(repository.created.single['diagnosis'], 'Brucelosis');
    expect(repository.created.single['recordType'], 'VACUNA');
    expect(find.text('Brucelosis'), findsAtLeastNWidgets(1));
    expect(find.text('Vacuna registrada correctamente.'), findsOneWidget);
  });

  testWidgets('health load errors are visible and retryable', (
    WidgetTester tester,
  ) async {
    final repository = _FakeHealthRepository()
      ..loadFailure = const ApiException(500, 'Servidor no disponible');
    await tester.pumpWidget(
      MaterialApp(home: SanidadScreen(repository: repository)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Servidor no disponible'), findsOneWidget);

    repository.loadFailure = null;
    await tester.ensureVisible(find.text('Intentar de nuevo'));
    await tester.tap(find.text('Intentar de nuevo'));
    await tester.pumpAndSettle();
    expect(
      find.text('No hay registros sanitarios disponibles'),
      findsOneWidget,
    );
  });
}

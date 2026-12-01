import 'package:gestion_ganadera/core/sync/sync_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ganadera/features/reproduccion/data/services/breeding_api_service.dart';
import 'package:gestion_ganadera/features/reproduccion/presentation/screens/reproduccion_screen.dart';

class _FakeBreedingRepository implements BreedingRepository {
  _FakeBreedingRepository({
    List<AnimalOption>? animals,
    List<BreedingRecord> records = const [],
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
        _records = List<BreedingRecord>.of(records);

  final List<AnimalOption> _animals;
  final List<BreedingRecord> _records;
  final List<Map<String, dynamic>> created = [];

  @override
  Future<List<AnimalOption>> listAnimals() async => _animals;

  @override
  Future<List<BreedingRecord>> listRecords() async => _records;

  @override
  Future<BreedingCreateResult> createRecord({
    required int animalId,
    required String animalTag,
    String? animalName,
    required String recordType,
    required DateTime recordedAt,
    String? notes,
  }) async {
    created.add({'animalId': animalId, 'recordType': recordType});
    final createdRecord = BreedingRecord(
      id: 99,
      animalId: animalId,
      animalTag: animalTag,
      animalName: animalName,
      recordType: recordType,
      recordedAt: recordedAt,
      notes: notes,
      status: 'ACTIVO',
    );
    _records.insert(0, createdRecord);
    return BreedingCreateResult(record: createdRecord, queuedOffline: false);
  }

  @override
  Future<BreedingDeleteResult> deleteRecord(int id) async {
    _records.removeWhere((r) => r.id == id);
    return const BreedingDeleteResult(queuedOffline: false);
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

void main() {
  testWidgets('reproduction screen renders without layout errors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReproduccionScreen(repository: _FakeBreedingRepository()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Control Reproducción'), findsOneWidget);
    expect(find.text('Historial Reproductivo'), findsOneWidget);
    expect(
      find.text('No hay eventos reproductivos registrados'),
      findsOneWidget,
    );
    expect(find.text('0'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pregnant KPI uses the latest event of each cow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _FakeBreedingRepository(
      records: [
        BreedingRecord(
          id: 1,
          animalId: 1,
          animalTag: 'VACA-1',
          recordType: 'PRENEZ',
          recordedAt: DateTime(2026, 1, 1),
          status: 'Gestante',
        ),
        BreedingRecord(
          id: 2,
          animalId: 1,
          animalTag: 'VACA-1',
          recordType: 'PARTO',
          recordedAt: DateTime(2026, 10, 1),
          status: 'Parto registrado',
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(home: ReproduccionScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    final pregnant = find.ancestor(
      of: find.text('Vacas gestantes hoy'),
      matching: find.byType(Column),
    );
    expect(
      find.descendant(of: pregnant.first, matching: find.text('0')),
      findsOneWidget,
    );
  });

  testWidgets('registering an event only offers females and persists it', (
    WidgetTester tester,
  ) async {
    final repository = _FakeBreedingRepository();
    await tester.pumpWidget(
      MaterialApp(home: ReproduccionScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    final button = find.text('Registrar Evento').first;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('Registrar Evento Reproductivo'), findsOneWidget);
    expect(find.text('VACA-1'), findsOneWidget);
    expect(find.text('TORO-1'), findsNothing);

    await tester.tap(find.text('Guardar Evento'));
    await tester.pumpAndSettle();

    expect(repository.created.single, {'animalId': 1, 'recordType': 'CELO'});
    expect(find.text('Evento reproductivo registrado.'), findsOneWidget);
  });
}







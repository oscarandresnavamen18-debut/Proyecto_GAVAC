import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ganadera/core/database/local_sync_queue_store.dart';
import 'package:gestion_ganadera/core/network/api_client.dart';
import 'package:gestion_ganadera/core/session/app_session.dart';
import 'package:gestion_ganadera/core/sync/validators/sync_payload_validator.dart';
import 'package:gestion_ganadera/features/produccion/data/services/production_api_service.dart';
import 'package:gestion_ganadera/features/produccion/presentation/screens/produccion_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _OfflineThenOnlineRepository implements ProductionRepository {
  _OfflineThenOnlineRepository({this.isOffline = true});

  static const List<AnimalOption> _animals = [AnimalOption(id: 1, tag: 'CH-205')];
  final List<ProductionRecord> serverRecords = [];
  bool isOffline;
  int _nextServerId = 100;

  @override
  Future<List<AnimalOption>> listAnimals() async {
    if (isOffline) {
      throw const ApiException(0, 'Sin conexión');
    }
    return _animals;
  }

  @override
  Future<List<ProductionRecord>> listRecords() async {
    if (isOffline) {
      throw const ApiException(0, 'Sin conexión');
    }
    return List.of(serverRecords);
  }

  @override
  Future<ProductionCreateResult> createRecords({
    required int animalId,
    double? milkLiters,
    double? weightKg,
  }) async {
    if (isOffline) {
      throw const ApiException(0, 'Sin conexión');
    }
    final now = DateTime.now().toUtc();
    final tag = _animals.firstWhere((a) => a.id == animalId).tag;
    final created = <ProductionRecord>[
      if (milkLiters != null)
        ProductionRecord(
          id: _nextServerId++,
          animalId: animalId,
          animalTag: tag,
          recordType: 'MILK',
          quantity: milkLiters,
          unit: 'L',
          recordedAt: now,
        ),
      if (weightKg != null)
        ProductionRecord(
          id: _nextServerId++,
          animalId: animalId,
          animalTag: tag,
          recordType: 'WEIGHT',
          quantity: weightKg,
          unit: 'kg',
          recordedAt: now,
        ),
    ];
    serverRecords.insertAll(0, created);
    return ProductionCreateResult(records: created, queuedOffline: false);
  }

  @override
  Future<ProductionDeleteResult> deleteRecord(int id) async {
    if (isOffline) {
      throw const ApiException(0, 'Sin conexión');
    }
    serverRecords.removeWhere((item) => item.id == id);
    return const ProductionDeleteResult(queuedOffline: false);
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSession.clear();
  });

  tearDown(() async {
    await AppSession.clear();
  });

  testWidgets(
    'offline mode keeps queued data across widget recreation without crashing',
    (WidgetTester tester) async {
      await AppSession.saveSession('token-prueba-offline');
      AppSession.isOfflineSession = true;
      const queueStore = LocalSyncQueueStore();
      final service = ProductionApiService(queueStore: queueStore);

      final createRes = await service.createRecords(
        animalId: 1,
        milkLiters: 22.5,
        weightKg: 435.0,
      );
      expect(createRes.queuedOffline, isTrue);
      expect(createRes.records, hasLength(2));

      final pendingBeforeRemount = await queueStore.getAll();
      expect(pendingBeforeRemount, hasLength(1));
      expect(pendingBeforeRemount.first.module, 'produccion');
      expect(pendingBeforeRemount.first.method, 'POST');
      expect(
        SyncPayloadValidator.validate(pendingBeforeRemount.first).isValid,
        isTrue,
      );

      final cachedAnimals = await service.listAnimals();
      expect(cachedAnimals, isEmpty);

      final cachedRecords = await service.listRecords();
      expect(cachedRecords, hasLength(2));

      await tester.pumpWidget(
        MaterialApp(
          home: ProduccionScreen(
            repository: ProductionApiService(queueStore: queueStore),
            queueStore: queueStore,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('22.5 L'), findsWidgets);
      expect(find.text('435 kg'), findsWidgets);
      expect(
        find.textContaining('Modo sin conexión activo · Pendientes en cola: 1'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        MaterialApp(
          home: ProduccionScreen(
            repository: ProductionApiService(queueStore: queueStore),
            queueStore: queueStore,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('22.5 L'), findsWidgets);
      expect(find.text('435 kg'), findsWidgets);
      expect(
        find.textContaining('Modo sin conexión activo · Pendientes en cola: 1'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'offline storage withstands high-volume batch writes and session reset',
    (WidgetTester tester) async {
      await AppSession.saveSession('token-lote-offline');
      AppSession.isOfflineSession = true;
      const queueStore = LocalSyncQueueStore();
      final service = ProductionApiService(queueStore: queueStore);

      for (var i = 1; i <= 50; i++) {
        final res = await service.createRecords(
          animalId: (i % 5) + 1,
          milkLiters: 10.0 + (i * 0.25),
          weightKg: i.isEven ? 400.0 + i : null,
        );
        expect(res.queuedOffline, isTrue);
      }

      final queueAfterBatch = await queueStore.getAll();
      expect(queueAfterBatch, hasLength(50));
      for (final item in queueAfterBatch) {
        expect(SyncPayloadValidator.validate(item).isValid, isTrue);
      }

      await AppSession.clear();
      await AppSession.saveSession('token-reingreso-offline');
      AppSession.isOfflineSession = true;

      final restoredService = ProductionApiService(queueStore: queueStore);
      final persistedRecords = await restoredService.listRecords();
      final persistedQueue = await queueStore.getAll();

      expect(persistedRecords, hasLength(75));
      expect(persistedQueue, hasLength(50));

      await tester.pumpWidget(
        MaterialApp(
          home: ProduccionScreen(
            repository: restoredService,
            queueStore: queueStore,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Modo sin conexión activo · Pendientes en cola: 50'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'offline session survives network failure and recovers cleanly when online',
    (WidgetTester tester) async {
      await AppSession.saveSession('token-prueba-sesion');
      AppSession.isOfflineSession = true;
      final repo = _OfflineThenOnlineRepository(isOffline: true);

      await tester.pumpWidget(
        MaterialApp(home: ProduccionScreen(repository: repo)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      AppSession.isOfflineSession = false;
      repo.isOffline = false;
      await tester.pumpWidget(
        MaterialApp(home: ProduccionScreen(repository: repo)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Registrar Producción'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
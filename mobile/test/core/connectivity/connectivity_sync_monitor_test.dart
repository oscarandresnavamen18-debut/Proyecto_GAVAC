import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ganadera/core/connectivity/connectivity_sync_monitor.dart';
import 'package:gestion_ganadera/core/database/local_sync_queue_store.dart';
import 'package:gestion_ganadera/core/session/app_session.dart';
import 'package:gestion_ganadera/core/sync/models/sync_queue_item.dart';
import 'package:gestion_ganadera/core/sync/sync_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSyncEngine extends SyncEngine {
  _FakeSyncEngine({
    required this.onSync,
  });

  final Future<SyncBatchSummary> Function() onSync;
  int calls = 0;

  @override
  Future<SyncBatchSummary> syncPending({int? referenceHeadCount}) async {
    calls++;
    return onSync();
  }
}

SyncQueueItem _pendingItem(String id) => SyncQueueItem(
      localId: id,
      module: 'sanidad',
      endpoint: '/api/v1/health-records',
      method: 'POST',
      payload: const {
        'animal_id': 1,
        'record_type': 'VACUNA',
        'diagnosis': 'Aftosa',
        'recorded_at': '2026-11-30',
      },
      createdAtIso: '2026-11-30T10:00:00Z',
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppSession.accessToken = 'test-token';
    AppSession.isOfflineSession = true;
  });

  tearDown(() async {
    await AppSession.clear();
  });

  test('no sondea ni sincroniza cuando no hay pendientes ni sesion offline', () async {
    AppSession.isOfflineSession = false;
    const store = LocalSyncQueueStore();
    var probeCalls = 0;
    final engine = _FakeSyncEngine(
      onSync: () async => const SyncBatchSummary(
        syncedCount: 0,
        failedCount: 0,
        stoppedOffline: false,
      ),
    );

    final monitor = ConnectivitySyncMonitor(
      queueStore: store,
      syncEngine: engine,
      probe: () async {
        probeCalls++;
        return true;
      },
    );

    await monitor.checkAndSync();

    expect(probeCalls, 0);
    expect(engine.calls, 0);
    expect(AppSession.isOfflineSession, isFalse);
  });

  test('desactiva isOfflineSession al recuperar red aunque no haya pendientes', () async {
    const store = LocalSyncQueueStore();
    var probeCalls = 0;
    final engine = _FakeSyncEngine(
      onSync: () async => const SyncBatchSummary(
        syncedCount: 0,
        failedCount: 0,
        stoppedOffline: false,
      ),
    );

    final monitor = ConnectivitySyncMonitor(
      queueStore: store,
      syncEngine: engine,
      probe: () async {
        probeCalls++;
        return true;
      },
    );

    await monitor.checkAndSync();

    expect(probeCalls, 1);
    expect(engine.calls, 0);
    expect(AppSession.isOfflineSession, isFalse);
  });

  test('no sincroniza cuando hay pendientes pero sigue sin conexion', () async {
    const store = LocalSyncQueueStore();
    await store.enqueue(_pendingItem('local-1'));

    var probeCalls = 0;
    final engine = _FakeSyncEngine(
      onSync: () async => const SyncBatchSummary(
        syncedCount: 1,
        failedCount: 0,
        stoppedOffline: false,
      ),
    );

    final monitor = ConnectivitySyncMonitor(
      queueStore: store,
      syncEngine: engine,
      probe: () async {
        probeCalls++;
        return false;
      },
    );

    await monitor.checkAndSync();

    expect(probeCalls, 1);
    expect(engine.calls, 0);
    expect(AppSession.isOfflineSession, isTrue);
  });

  test('sincroniza pendientes y desactiva isOfflineSession al recuperar red', () async {
    const store = LocalSyncQueueStore();
    await store.enqueue(_pendingItem('local-2'));

    SyncBatchSummary? notifiedSummary;
    final engine = _FakeSyncEngine(
      onSync: () async => const SyncBatchSummary(
        syncedCount: 1,
        failedCount: 0,
        stoppedOffline: false,
      ),
    );

    final monitor = ConnectivitySyncMonitor(
      queueStore: store,
      syncEngine: engine,
      probe: () async => true,
      onSyncComplete: (summary) => notifiedSummary = summary,
    );

    await monitor.checkAndSync();

    expect(engine.calls, 1);
    expect(AppSession.isOfflineSession, isFalse);
    expect(notifiedSummary?.syncedCount, 1);
  });

  test('evita disparos concurrentes mientras una verificacion esta en curso', () async {
    const store = LocalSyncQueueStore();
    await store.enqueue(_pendingItem('local-3'));

    final gate = Completer<bool>();
    final engine = _FakeSyncEngine(
      onSync: () async => const SyncBatchSummary(
        syncedCount: 1,
        failedCount: 0,
        stoppedOffline: false,
      ),
    );

    final monitor = ConnectivitySyncMonitor(
      queueStore: store,
      syncEngine: engine,
      probe: () => gate.future,
    );

    final first = monitor.checkAndSync();
    final second = monitor.checkAndSync();
    gate.complete(true);
    await Future.wait([first, second]);

    expect(engine.calls, 1);
  });
}


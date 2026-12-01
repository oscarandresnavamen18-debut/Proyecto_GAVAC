import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../database/local_sync_queue_store.dart';
import '../network/api_client.dart';
import '../session/app_session.dart';
import '../sync/sync_engine.dart';

typedef ConnectivityProbe = Future<bool> Function();
typedef OnSyncComplete = void Function(SyncBatchSummary summary);

class ConnectivitySyncMonitor {
  ConnectivitySyncMonitor({
    LocalSyncQueueStore queueStore = const LocalSyncQueueStore(),
    SyncEngine? syncEngine,
    ConnectivityProbe? probe,
    this.pollInterval = const Duration(seconds: 25),
    this.onSyncComplete,
  })  : _queueStore = queueStore,
        _syncEngine = syncEngine ?? SyncEngine(store: queueStore),
        _probe = probe ?? _defaultHttpProbe;

  final LocalSyncQueueStore _queueStore;
  final SyncEngine _syncEngine;
  final ConnectivityProbe _probe;
  final Duration pollInterval;
  final OnSyncComplete? onSyncComplete;

  Timer? _timer;
  bool _started = false;
  bool _isChecking = false;

  static Future<bool> _defaultHttpProbe() async {
    try {
      final uri = Uri.parse('${ApiClient.baseUrl}/api/v1/farms');
      final response = await http
          .get(
            uri,
            headers: {
              if (AppSession.accessToken != null &&
                  AppSession.accessToken!.isNotEmpty)
                'Authorization': 'Bearer ${AppSession.accessToken}',
            },
          )
          .timeout(const Duration(seconds: 4));
      return response.statusCode > 0;
    } catch (_) {
      return false;
    }
  }

  void start() {
    if (_started) return;
    _started = true;
    unawaited(checkAndSync());
    _timer = Timer.periodic(pollInterval, (_) {
      unawaited(checkAndSync());
    });
  }

  void stop() {
    _started = false;
    _timer?.cancel();
    _timer = null;
  }

  Future<void> checkAndSync() async {
    if (_isChecking) return;
    final token = AppSession.accessToken;
    if (token == null || token.isEmpty) return;

    _isChecking = true;
    try {
      final items = await _queueStore.getAll();
      final hasPending = items.isNotEmpty;
      if (!hasPending && !AppSession.isOfflineSession) return;

      final online = await _probe();
      if (!online) return;

      if (AppSession.isOfflineSession) {
        AppSession.isOfflineSession = false;
        unawaited(AppSession.loadProfile());
      }

      if (!hasPending) return;

      final summary = await _syncEngine.syncPending();
      if (!summary.stoppedOffline && summary.syncedCount > 0) {
        AppSession.isOfflineSession = false;
        onSyncComplete?.call(summary);
      }
    } catch (error) {
      debugPrint('ConnectivitySyncMonitor error: $error');
    } finally {
      _isChecking = false;
    }
  }
}

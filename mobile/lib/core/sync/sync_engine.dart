import '../database/local_sync_queue_store.dart';
import '../network/api_client.dart';
import '../session/app_session.dart';
import 'models/sync_queue_item.dart';
import 'validators/sync_payload_validator.dart';

class SyncBatchSummary {
  const SyncBatchSummary({
    required this.syncedCount,
    required this.failedCount,
    required this.stoppedOffline,
    this.reviewCount = 0,
  });

  final int syncedCount;
  final int failedCount;
  final bool stoppedOffline;
  final int reviewCount;
}

class SyncEngine {
  SyncEngine({LocalSyncQueueStore? store})
      : _store = store ?? const LocalSyncQueueStore();

  final LocalSyncQueueStore _store;
  bool _isSyncing = false;

  Future<void> approveForSync(
    String localId, {
    Map<String, dynamic>? updatedPayload,
  }) async {
    final items = await _store.getAll();
    for (final item in items) {
      if (item.localId == localId) {
        await _store.updateItem(
          item.copyWith(
            status: SyncItemStatus.pending,
            errorMessage: null,
            payload: updatedPayload ?? item.payload,
          ),
        );
        break;
      }
    }
  }

  Future<SyncBatchSummary> syncPending({int? referenceHeadCount}) async {
    if (_isSyncing) {
      return const SyncBatchSummary(
        syncedCount: 0,
        failedCount: 0,
        stoppedOffline: false,
      );
    }

    final token = AppSession.accessToken;
    if (token == null || token.isEmpty) {
      return const SyncBatchSummary(
        syncedCount: 0,
        failedCount: 0,
        stoppedOffline: true,
      );
    }

    _isSyncing = true;
    try {
      final items = await _store.getAll();
      var syncedCount = 0;
      var failedCount = 0;
      var reviewCount = 0;

      for (final item in items) {
        if (item.status == SyncItemStatus.synced) continue;
        if (item.status == SyncItemStatus.needsReview) {
          reviewCount++;
          continue;
        }

        final validation = SyncPayloadValidator.validate(
          item,
          referenceHeadCount: referenceHeadCount,
        );

        if (validation.requiresReview) {
          await _store.updateItem(
            item.copyWith(
              status: SyncItemStatus.needsReview,
              errorMessage: validation.message,
            ),
          );
          reviewCount++;
          continue;
        }

        if (!validation.isValid) {
          await _store.updateItem(
            item.copyWith(
              status: SyncItemStatus.error,
              errorMessage: validation.message,
            ),
          );
          failedCount++;
          continue;
        }

        try {
          switch (item.method.toUpperCase()) {
            case 'POST':
              await ApiClient.post(item.endpoint, item.payload, token: token);
            case 'PATCH':
              await ApiClient.patch(item.endpoint, item.payload, token: token);
            case 'DELETE':
              await ApiClient.delete(item.endpoint, token: token);
            default:
              throw ApiException(
                400,
                'Metodo HTTP no soportado: ${item.method}',
              );
          }
          await _store.updateItem(
            item.copyWith(status: SyncItemStatus.synced, errorMessage: null),
          );
          syncedCount++;
        } on ApiException catch (error) {
          if (error.statusCode == 0) {
            return SyncBatchSummary(
              syncedCount: syncedCount,
              failedCount: failedCount,
              reviewCount: reviewCount,
              stoppedOffline: true,
            );
          }
          await _store.updateItem(
            item.copyWith(
              status: SyncItemStatus.error,
              errorMessage: error.message,
            ),
          );
          failedCount++;
        } catch (error) {
          await _store.updateItem(
            item.copyWith(
              status: SyncItemStatus.error,
              errorMessage: error.toString(),
            ),
          );
          failedCount++;
        }
      }

      await _store.removeSynced();
      return SyncBatchSummary(
        syncedCount: syncedCount,
        failedCount: failedCount,
        reviewCount: reviewCount,
        stoppedOffline: false,
      );
    } finally {
      _isSyncing = false;
    }
  }
}

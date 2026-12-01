enum SyncItemStatus { pending, needsReview, synced, error }

class SyncQueueItem {
  const SyncQueueItem({
    required this.localId,
    required this.module,
    required this.endpoint,
    required this.method,
    required this.payload,
    required this.createdAtIso,
    this.status = SyncItemStatus.pending,
    this.errorMessage,
  });

  final String localId;
  final String module;
  final String endpoint;
  final String method;
  final Map<String, dynamic> payload;
  final String createdAtIso;
  final SyncItemStatus status;
  final String? errorMessage;

  SyncQueueItem copyWith({
    SyncItemStatus? status,
    String? errorMessage,
    Map<String, dynamic>? payload,
  }) =>
      SyncQueueItem(
        localId: localId,
        module: module,
        endpoint: endpoint,
        method: method,
        payload: payload ?? this.payload,
        createdAtIso: createdAtIso,
        status: status ?? this.status,
        errorMessage: errorMessage,
      );

  Map<String, dynamic> toJson() => {
        'localId': localId,
        'module': module,
        'endpoint': endpoint,
        'method': method,
        'payload': payload,
        'createdAtIso': createdAtIso,
        'status': status.name,
        'errorMessage': errorMessage,
      };

  factory SyncQueueItem.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] as String? ?? 'pending';
    final status = SyncItemStatus.values.firstWhere(
      (item) => item.name == rawStatus,
      orElse: () => SyncItemStatus.pending,
    );
    return SyncQueueItem(
      localId: json['localId'] as String? ?? '',
      module: json['module'] as String? ?? '',
      endpoint: json['endpoint'] as String? ?? '',
      method: json['method'] as String? ?? 'POST',
      payload: Map<String, dynamic>.from(
        json['payload'] as Map? ?? const {},
      ),
      createdAtIso: json['createdAtIso'] as String? ?? '',
      status: status,
      errorMessage: json['errorMessage'] as String?,
    );
  }
}

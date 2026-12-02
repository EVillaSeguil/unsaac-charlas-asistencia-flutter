import '../../domain/entities/sync_queue_item.dart';

class SyncQueueModel extends SyncQueueItem {
  const SyncQueueModel({
    required super.id,
    required super.entityType,
    required super.entityId,
    required super.operation,
    required super.payloadJson,
    required super.status,
    required super.attempts,
    required super.createdAt,
    super.lastError,
  });

  factory SyncQueueModel.fromDbMap(Map<String, dynamic> map) {
    return SyncQueueModel(
      id: map['id'] as String,
      entityType: map['entity_type'] as String,
      entityId: map['entity_id'] as String,
      operation: map['operation'] as String,
      payloadJson: map['payload_json'] as String,
      status: map['status'] as String,
      attempts: (map['attempts'] as num).toInt(),
      lastError: map['last_error'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

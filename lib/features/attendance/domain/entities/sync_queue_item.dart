/// Elemento pendiente en la cola transaccional Offline-First.
class SyncQueueItem {
  const SyncQueueItem({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payloadJson,
    required this.status,
    required this.attempts,
    required this.createdAt,
    this.lastError,
  });

  final String id;
  final String entityType;
  final String entityId;
  final String operation;
  final String payloadJson;
  final String status;
  final int attempts;
  final DateTime createdAt;
  final String? lastError;

  String get humanTitle {
    switch (operation) {
      case 'register_attendance':
        return 'Registro de asistencia ($entityId)';
      case 'validate_attendance':
        return 'Validación de comprobante ($entityId)';
      case 'upsert_talk':
        return 'Publicación/edición de charla ($entityId)';
      default:
        return 'Operación $operation';
    }
  }
}

/// Resumen de ejecución de sincronización.
class SyncSummary {
  const SyncSummary({
    required this.processed,
    required this.succeeded,
    required this.failed,
    required this.pulledTalks,
    required this.message,
  });

  final int processed;
  final int succeeded;
  final int failed;
  final int pulledTalks;
  final String message;
}

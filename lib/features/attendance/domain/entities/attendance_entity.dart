/// Método utilizado por el estudiante para registrar asistencia.
enum AttendanceMethod {
  qr('qr', 'Escaneo QR Dinámico'),
  proof('proof', 'Comprobante PDF/Foto'),
  nearby('nearby', 'Detección Cercana (BLE)');

  const AttendanceMethod(this.value, this.label);

  final String value;
  final String label;

  static AttendanceMethod fromValue(String raw) {
    return AttendanceMethod.values.firstWhere(
      (m) => m.value == raw,
      orElse: () => AttendanceMethod.qr,
    );
  }
}

/// Estado académico de validación de la asistencia.
enum ValidationStatus {
  approved('approved', 'Aprobada'),
  pending('pending', 'Pendiente'),
  rejected('rejected', 'Rechazada');

  const ValidationStatus(this.value, this.label);

  final String value;
  final String label;

  static ValidationStatus fromValue(String raw) {
    return ValidationStatus.values.firstWhere(
      (s) => s.value == raw,
      orElse: () => ValidationStatus.pending,
    );
  }
}

/// Estado de replicación Offline-First con el servidor REST.
enum SyncStatus {
  synced('synced', 'Sincronizado'),
  pendingCreate('pending_create', 'Pendiente de subida'),
  pendingUpdate('pending_update', 'Pendiente de actualización'),
  syncError('sync_error', 'Error al sincronizar');

  const SyncStatus(this.value, this.label);

  final String value;
  final String label;

  bool get isPending => this != SyncStatus.synced;

  static SyncStatus fromValue(String raw) {
    return SyncStatus.values.firstWhere(
      (s) => s.value == raw,
      orElse: () => SyncStatus.pendingCreate,
    );
  }
}

/// Registro de asistencia a una charla UNSAAC.
class AttendanceEntity {
  const AttendanceEntity({
    required this.id,
    required this.talkId,
    required this.talkTitle,
    required this.talkArea,
    required this.talkHours,
    required this.studentId,
    required this.studentCode,
    required this.studentName,
    required this.method,
    required this.validationStatus,
    required this.syncStatus,
    required this.registeredAt,
    this.qrToken,
    this.proofPath,
    this.proofName,
    this.proofType,
    this.studentNote,
    this.reviewerNote,
    this.validatedAt,
    this.validatedBy,
    this.syncedAt,
  });

  final String id;
  final String talkId;
  final String talkTitle;
  final String talkArea;
  final double talkHours;
  final String studentId;
  final String studentCode;
  final String studentName;
  final AttendanceMethod method;
  final ValidationStatus validationStatus;
  final SyncStatus syncStatus;
  final DateTime registeredAt;
  final String? qrToken;
  final String? proofPath;
  final String? proofName;
  final String? proofType;
  final String? studentNote;
  final String? reviewerNote;
  final DateTime? validatedAt;
  final String? validatedBy;
  final DateTime? syncedAt;

  AttendanceEntity copyWith({
    String? id,
    String? talkId,
    String? talkTitle,
    String? talkArea,
    double? talkHours,
    String? studentId,
    String? studentCode,
    String? studentName,
    AttendanceMethod? method,
    ValidationStatus? validationStatus,
    SyncStatus? syncStatus,
    DateTime? registeredAt,
    String? qrToken,
    String? proofPath,
    String? proofName,
    String? proofType,
    String? studentNote,
    String? reviewerNote,
    DateTime? validatedAt,
    String? validatedBy,
    DateTime? syncedAt,
  }) {
    return AttendanceEntity(
      id: id ?? this.id,
      talkId: talkId ?? this.talkId,
      talkTitle: talkTitle ?? this.talkTitle,
      talkArea: talkArea ?? this.talkArea,
      talkHours: talkHours ?? this.talkHours,
      studentId: studentId ?? this.studentId,
      studentCode: studentCode ?? this.studentCode,
      studentName: studentName ?? this.studentName,
      method: method ?? this.method,
      validationStatus: validationStatus ?? this.validationStatus,
      syncStatus: syncStatus ?? this.syncStatus,
      registeredAt: registeredAt ?? this.registeredAt,
      qrToken: qrToken ?? this.qrToken,
      proofPath: proofPath ?? this.proofPath,
      proofName: proofName ?? this.proofName,
      proofType: proofType ?? this.proofType,
      studentNote: studentNote ?? this.studentNote,
      reviewerNote: reviewerNote ?? this.reviewerNote,
      validatedAt: validatedAt ?? this.validatedAt,
      validatedBy: validatedBy ?? this.validatedBy,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }
}

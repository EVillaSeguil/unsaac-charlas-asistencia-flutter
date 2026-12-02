import '../../domain/entities/attendance_entity.dart';

class AttendanceModel extends AttendanceEntity {
  const AttendanceModel({
    required super.id,
    required super.talkId,
    required super.talkTitle,
    required super.talkArea,
    required super.talkHours,
    required super.studentId,
    required super.studentCode,
    required super.studentName,
    required super.method,
    required super.validationStatus,
    required super.syncStatus,
    required super.registeredAt,
    super.qrToken,
    super.proofPath,
    super.proofName,
    super.proofType,
    super.studentNote,
    super.reviewerNote,
    super.validatedAt,
    super.validatedBy,
    super.syncedAt,
  });

  factory AttendanceModel.fromEntity(AttendanceEntity entity) {
    return AttendanceModel(
      id: entity.id,
      talkId: entity.talkId,
      talkTitle: entity.talkTitle,
      talkArea: entity.talkArea,
      talkHours: entity.talkHours,
      studentId: entity.studentId,
      studentCode: entity.studentCode,
      studentName: entity.studentName,
      method: entity.method,
      validationStatus: entity.validationStatus,
      syncStatus: entity.syncStatus,
      registeredAt: entity.registeredAt,
      qrToken: entity.qrToken,
      proofPath: entity.proofPath,
      proofName: entity.proofName,
      proofType: entity.proofType,
      studentNote: entity.studentNote,
      reviewerNote: entity.reviewerNote,
      validatedAt: entity.validatedAt,
      validatedBy: entity.validatedBy,
      syncedAt: entity.syncedAt,
    );
  }

  factory AttendanceModel.fromDbMap(Map<String, dynamic> map) {
    return AttendanceModel(
      id: map['id'] as String,
      talkId: map['talk_id'] as String,
      talkTitle: map['talk_title'] as String,
      talkArea: map['talk_area'] as String,
      talkHours: (map['talk_hours'] as num).toDouble(),
      studentId: map['student_id'] as String,
      studentCode: map['student_code'] as String,
      studentName: map['student_name'] as String,
      method: AttendanceMethod.fromValue(map['method'] as String),
      validationStatus: ValidationStatus.fromValue(
        map['validation_status'] as String,
      ),
      syncStatus: SyncStatus.fromValue(map['sync_status'] as String),
      qrToken: map['qr_token'] as String?,
      proofPath: map['proof_path'] as String?,
      proofName: map['proof_name'] as String?,
      proofType: map['proof_type'] as String?,
      studentNote: map['student_note'] as String?,
      reviewerNote: map['reviewer_note'] as String?,
      registeredAt: DateTime.parse(map['registered_at'] as String),
      validatedAt: map['validated_at'] != null
          ? DateTime.parse(map['validated_at'] as String)
          : null,
      validatedBy: map['validated_by'] as String?,
      syncedAt: map['synced_at'] != null
          ? DateTime.parse(map['synced_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'id': id,
      'talk_id': talkId,
      'talk_title': talkTitle,
      'talk_area': talkArea,
      'talk_hours': talkHours,
      'student_id': studentId,
      'student_code': studentCode,
      'student_name': studentName,
      'method': method.value,
      'validation_status': validationStatus.value,
      'sync_status': syncStatus.value,
      'qr_token': qrToken,
      'proof_path': proofPath,
      'proof_name': proofName,
      'proof_type': proofType,
      'student_note': studentNote,
      'reviewer_note': reviewerNote,
      'registered_at': registeredAt.toIso8601String(),
      'validated_at': validatedAt?.toIso8601String(),
      'validated_by': validatedBy,
      'synced_at': syncedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'talk_id': talkId,
      'talk_title': talkTitle,
      'talk_area': talkArea,
      'talk_hours': talkHours,
      'student_id': studentId,
      'student_code': studentCode,
      'student_name': studentName,
      'method': method.value,
      'validation_status': validationStatus.value,
      'qr_token': qrToken,
      'proof_name': proofName,
      'proof_type': proofType,
      'student_note': studentNote,
      'reviewer_note': reviewerNote,
      'registered_at': registeredAt.toIso8601String(),
      'validated_at': validatedAt?.toIso8601String(),
      'validated_by': validatedBy,
    };
  }
}

import '../entities/attendance_entity.dart';
import '../entities/sync_queue_item.dart';
import '../repositories/attendance_repository.dart';

class RegisterQrAttendanceUseCase {
  const RegisterQrAttendanceUseCase(this._repository);

  final AttendanceRepository _repository;

  Future<AttendanceEntity> call({
    required String rawQrToken,
    required String studentId,
    required String studentCode,
    required String studentName,
  }) {
    return _repository.registerQrAttendance(
      rawQrToken: rawQrToken,
      studentId: studentId,
      studentCode: studentCode,
      studentName: studentName,
    );
  }
}

class RegisterProofAttendanceUseCase {
  const RegisterProofAttendanceUseCase(this._repository);

  final AttendanceRepository _repository;

  Future<AttendanceEntity> call({
    required String talkId,
    required String studentId,
    required String studentCode,
    required String studentName,
    required String sourceFilePath,
    required String fileName,
    required String proofType,
    String? studentNote,
  }) {
    return _repository.registerProofAttendance(
      talkId: talkId,
      studentId: studentId,
      studentCode: studentCode,
      studentName: studentName,
      sourceFilePath: sourceFilePath,
      fileName: fileName,
      proofType: proofType,
      studentNote: studentNote,
    );
  }
}

class RegisterNearbyAttendanceUseCase {
  const RegisterNearbyAttendanceUseCase(this._repository);

  final AttendanceRepository _repository;

  Future<AttendanceEntity> call({
    required String talkId,
    required String beaconToken,
    required String studentId,
    required String studentCode,
    required String studentName,
  }) {
    return _repository.registerNearbyAttendance(
      talkId: talkId,
      beaconToken: beaconToken,
      studentId: studentId,
      studentCode: studentCode,
      studentName: studentName,
    );
  }
}

class GetStudentAttendancesUseCase {
  const GetStudentAttendancesUseCase(this._repository);

  final AttendanceRepository _repository;

  Future<List<AttendanceEntity>> call(String studentId) {
    return _repository.getStudentAttendances(studentId);
  }
}

class GetAllAttendancesUseCase {
  const GetAllAttendancesUseCase(this._repository);

  final AttendanceRepository _repository;

  Future<List<AttendanceEntity>> call({String? talkId}) {
    return _repository.getAllAttendances(talkId: talkId);
  }
}

class ValidateAttendanceUseCase {
  const ValidateAttendanceUseCase(this._repository);

  final AttendanceRepository _repository;

  Future<AttendanceEntity> call({
    required String attendanceId,
    required ValidationStatus decision,
    required String reviewerName,
    String? reviewerNote,
  }) {
    return _repository.validateAttendance(
      attendanceId: attendanceId,
      decision: decision,
      reviewerName: reviewerName,
      reviewerNote: reviewerNote,
    );
  }
}

class SyncPendingOperationsUseCase {
  const SyncPendingOperationsUseCase(this._repository);

  final AttendanceRepository _repository;

  Future<SyncSummary> call() => _repository.syncPendingOperations();
}

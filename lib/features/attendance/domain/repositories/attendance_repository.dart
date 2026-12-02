import '../entities/attendance_entity.dart';
import '../entities/sync_queue_item.dart';

abstract class AttendanceRepository {
  Future<AttendanceEntity> registerQrAttendance({
    required String rawQrToken,
    required String studentId,
    required String studentCode,
    required String studentName,
  });

  Future<AttendanceEntity> registerProofAttendance({
    required String talkId,
    required String studentId,
    required String studentCode,
    required String studentName,
    required String sourceFilePath,
    required String fileName,
    required String proofType,
    String? studentNote,
  });

  Future<AttendanceEntity> registerNearbyAttendance({
    required String talkId,
    required String beaconToken,
    required String studentId,
    required String studentCode,
    required String studentName,
  });

  Future<List<AttendanceEntity>> getStudentAttendances(String studentId);

  Future<List<AttendanceEntity>> getAllAttendances({String? talkId});

  Future<AttendanceEntity> validateAttendance({
    required String attendanceId,
    required ValidationStatus decision,
    required String reviewerName,
    String? reviewerNote,
  });

  Future<List<SyncQueueItem>> getPendingQueue();

  Future<int> getPendingQueueCount();

  Future<SyncSummary> syncPendingOperations();
}

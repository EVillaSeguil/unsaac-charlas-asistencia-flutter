import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../models/attendance_model.dart';
import '../models/sync_queue_model.dart';

class AttendanceLocalDataSource {
  AttendanceLocalDataSource({required AppDatabase database}) : _db = database.raw;

  final Database _db;

  Future<AttendanceModel?> findByTalkAndStudent({
    required String talkId,
    required String studentId,
  }) async {
    final rows = await _db.query(
      'attendances',
      where: 'talk_id = ? AND student_id = ?',
      whereArgs: [talkId, studentId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AttendanceModel.fromDbMap(rows.first);
  }

  Future<AttendanceModel?> getById(String id) async {
    final rows = await _db.query(
      'attendances',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AttendanceModel.fromDbMap(rows.first);
  }

  Future<void> upsertAttendance(AttendanceModel attendance) async {
    await _db.insert(
      'attendances',
      attendance.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<AttendanceModel>> getStudentAttendances(String studentId) async {
    final rows = await _db.query(
      'attendances',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'registered_at DESC',
    );
    return rows.map(AttendanceModel.fromDbMap).toList();
  }

  Future<List<AttendanceModel>> getAllAttendances({String? talkId}) async {
    final rows = await _db.query(
      'attendances',
      where: talkId != null && talkId.isNotEmpty ? 'talk_id = ?' : null,
      whereArgs: talkId != null && talkId.isNotEmpty ? [talkId] : null,
      orderBy: 'registered_at DESC',
    );
    return rows.map(AttendanceModel.fromDbMap).toList();
  }

  Future<void> enqueueSync({
    required String id,
    required String entityType,
    required String entityId,
    required String operation,
    required String payloadJson,
  }) async {
    await _db.delete(
      'sync_queue',
      where: 'entity_type = ? AND entity_id = ? AND operation = ? AND status != ?',
      whereArgs: [entityType, entityId, operation, 'done'],
    );
    await _db.insert('sync_queue', {
      'id': id,
      'entity_type': entityType,
      'entity_id': entityId,
      'operation': operation,
      'payload_json': payloadJson,
      'status': 'pending',
      'attempts': 0,
      'last_error': null,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<SyncQueueModel>> getPendingQueue() async {
    final rows = await _db.query(
      'sync_queue',
      where: "status IN ('pending', 'failed')",
      orderBy: 'created_at ASC',
    );
    return rows.map(SyncQueueModel.fromDbMap).toList();
  }

  Future<int> getPendingQueueCount() async {
    final res = await _db.rawQuery(
      "SELECT COUNT(*) as c FROM sync_queue WHERE status IN ('pending', 'failed')",
    );
    return (res.first['c'] as num?)?.toInt() ?? 0;
  }

  Future<void> markQueueDone(String queueId) async {
    await _db.delete(
      'sync_queue',
      where: 'id = ?',
      whereArgs: [queueId],
    );
  }

  Future<void> markQueueFailed({
    required String queueId,
    required int attempts,
    required String error,
  }) async {
    await _db.update(
      'sync_queue',
      {
        'status': 'failed',
        'attempts': attempts,
        'last_error': error,
      },
      where: 'id = ?',
      whereArgs: [queueId],
    );
  }

  Future<void> markAttendanceSynced(String attendanceId) async {
    await _db.update(
      'attendances',
      {
        'sync_status': 'synced',
        'synced_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [attendanceId],
    );
  }

  Future<void> markTalkSynced(String talkId) async {
    await _db.update(
      'talks',
      {'is_synced': 1},
      where: 'id = ?',
      whereArgs: [talkId],
    );
  }

  /// Copia el comprobante adjunto al directorio persistente de la app para
  /// disponibilidad offline confiable aunque se limpie la caché temporal.
  Future<String> persistProofFile({
    required String sourceFilePath,
    required String attendanceId,
    required String originalFileName,
  }) async {
    final source = File(sourceFilePath);
    if (!await source.exists()) {
      return sourceFilePath;
    }
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final proofsDir = Directory(p.join(appDir.path, 'proofs'));
      if (!await proofsDir.exists()) {
        await proofsDir.create(recursive: true);
      }
      final ext = p.extension(originalFileName).isNotEmpty
          ? p.extension(originalFileName)
          : p.extension(sourceFilePath);
      final targetPath = p.join(proofsDir.path, '$attendanceId$ext');
      final copied = await source.copy(targetPath);
      return copied.path;
    } catch (_) {
      return sourceFilePath;
    }
  }

  Future<String?> encodeProofBase64(String? proofPath) async {
    if (proofPath == null || proofPath.isEmpty) return null;
    try {
      final file = File(proofPath);
      if (!await file.exists()) return null;
      final len = await file.length();
      if (len > 4 * 1024 * 1024) return null;
      final bytes = await file.readAsBytes();
      return base64Encode(bytes);
    } catch (_) {
      return null;
    }
  }

  Future<String?> persistProofBase64({
    required String base64Data,
    required String attendanceId,
    required String fileName,
  }) async {
    try {
      final bytes = base64Decode(base64Data);
      final appDir = await getApplicationDocumentsDirectory();
      final proofsDir = Directory(p.join(appDir.path, 'proofs'));
      if (!await proofsDir.exists()) {
        await proofsDir.create(recursive: true);
      }
      final ext = p.extension(fileName);
      final targetPath = p.join(proofsDir.path, '$attendanceId$ext');
      final file = File(targetPath);
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }
}

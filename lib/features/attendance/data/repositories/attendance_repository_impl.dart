import 'dart:convert';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/utils/qr_token_service.dart';
import '../../../talks/data/datasources/talk_local_datasource.dart';
import '../../../talks/data/datasources/talk_remote_datasource.dart';
import '../../../talks/data/models/talk_model.dart';
import '../../../talks/domain/repositories/talk_repository.dart';
import '../../domain/entities/attendance_entity.dart';
import '../../domain/entities/sync_queue_item.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../datasources/attendance_local_datasource.dart';
import '../datasources/attendance_remote_datasource.dart';
import '../models/attendance_model.dart';

class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl({
    required AttendanceLocalDataSource localDataSource,
    required AttendanceRemoteDataSource remoteDataSource,
    required TalkLocalDataSource talkLocalDataSource,
    required TalkRemoteDataSource talkRemoteDataSource,
    required this._talkRepository,
    required this._networkInfo,
    required this._qrTokenService,
  })  : _local = localDataSource,
        _remote = remoteDataSource,
        _talkLocal = talkLocalDataSource,
        _talkRemote = talkRemoteDataSource;

  static const _uuid = Uuid();

  final AttendanceLocalDataSource _local;
  final AttendanceRemoteDataSource _remote;
  final TalkLocalDataSource _talkLocal;
  final TalkRemoteDataSource _talkRemote;
  final TalkRepository _talkRepository;
  final NetworkInfo _networkInfo;
  final QrTokenService _qrTokenService;

  @override
  Future<AttendanceEntity> registerQrAttendance({
    required String rawQrToken,
    required String studentId,
    required String studentCode,
    required String studentName,
  }) async {
    final verified = _qrTokenService.verifyRawQr(rawQrToken);
    final talk = await _talkLocal.getTalkById(verified.talkId);
    if (talk == null) {
      throw const QrException(
        'La charla asociada a este QR no existe en el catálogo local.',
      );
    }

    final existing = await _local.findByTalkAndStudent(
      talkId: talk.id,
      studentId: studentId,
    );
    if (existing != null) {
      throw const QrException(
        'Ya tienes una asistencia registrada para esta charla.',
      );
    }

    final now = DateTime.now();
    final attendance = AttendanceModel(
      id: 'ATT-${_uuid.v4().substring(0, 8)}',
      talkId: talk.id,
      talkTitle: talk.title,
      talkArea: talk.area,
      talkHours: talk.durationHours,
      studentId: studentId,
      studentCode: studentCode,
      studentName: studentName,
      method: AttendanceMethod.qr,
      validationStatus: ValidationStatus.approved,
      syncStatus: SyncStatus.pendingCreate,
      qrToken: verified.shortCode,
      studentNote:
          'Validación presencial mediante QR dinámico ${verified.shortCode}',
      registeredAt: now,
      validatedAt: now,
      validatedBy: 'Sistema QR Dinámico',
    );

    await _local.upsertAttendance(attendance);
    await _local.enqueueSync(
      id: _uuid.v4(),
      entityType: 'attendance',
      entityId: attendance.id,
      operation: 'register_attendance',
      payloadJson: jsonEncode(attendance.toJson()),
    );

    return _tryImmediateAttendanceSync(attendance);
  }

  @override
  Future<AttendanceEntity> registerProofAttendance({
    required String talkId,
    required String studentId,
    required String studentCode,
    required String studentName,
    required String sourceFilePath,
    required String fileName,
    required String proofType,
    String? studentNote,
  }) async {
    final talk = await _talkLocal.getTalkById(talkId);
    if (talk == null) {
      throw const CacheException('No se encontró la charla seleccionada.');
    }

    final existing = await _local.findByTalkAndStudent(
      talkId: talk.id,
      studentId: studentId,
    );
    if (existing != null) {
      throw const CacheException(
        'Ya registraste asistencia o comprobante para esta charla.',
      );
    }

    final attendanceId = 'ATT-${_uuid.v4().substring(0, 8)}';
    final savedPath = await _local.persistProofFile(
      sourceFilePath: sourceFilePath,
      attendanceId: attendanceId,
      originalFileName: fileName,
    );

    final attendance = AttendanceModel(
      id: attendanceId,
      talkId: talk.id,
      talkTitle: talk.title,
      talkArea: talk.area,
      talkHours: talk.durationHours,
      studentId: studentId,
      studentCode: studentCode,
      studentName: studentName,
      method: AttendanceMethod.proof,
      validationStatus: ValidationStatus.pending,
      syncStatus: SyncStatus.pendingCreate,
      proofPath: savedPath,
      proofName: fileName,
      proofType: proofType,
      studentNote: studentNote?.trim().isNotEmpty == true
          ? studentNote!.trim()
          : 'Comprobante adjunto por contingencia.',
      registeredAt: DateTime.now(),
    );

    final proofBase64 = await _local.encodeProofBase64(savedPath);
    final payload = attendance.toJson(proofBase64: proofBase64);

    await _local.upsertAttendance(attendance);
    await _local.enqueueSync(
      id: _uuid.v4(),
      entityType: 'attendance',
      entityId: attendance.id,
      operation: 'register_attendance',
      payloadJson: jsonEncode(payload),
    );

    return _tryImmediateAttendanceSync(attendance, customPayload: payload);
  }

  @override
  Future<AttendanceEntity> registerNearbyAttendance({
    required String talkId,
    required String beaconToken,
    required String studentId,
    required String studentCode,
    required String studentName,
  }) async {
    final talk = await _talkLocal.getTalkById(talkId);
    if (talk == null) {
      throw const CacheException('La charla detectada no existe en catálogo.');
    }

    final existing = await _local.findByTalkAndStudent(
      talkId: talk.id,
      studentId: studentId,
    );
    if (existing != null) {
      throw const CacheException(
        'Ya tienes una asistencia registrada para esta charla.',
      );
    }

    final now = DateTime.now();
    final attendance = AttendanceModel(
      id: 'ATT-${_uuid.v4().substring(0, 8)}',
      talkId: talk.id,
      talkTitle: talk.title,
      talkArea: talk.area,
      talkHours: talk.durationHours,
      studentId: studentId,
      studentCode: studentCode,
      studentName: studentName,
      method: AttendanceMethod.nearby,
      validationStatus: ValidationStatus.approved,
      syncStatus: SyncStatus.pendingCreate,
      qrToken: beaconToken,
      studentNote: 'Registro por proximidad Bluetooth ($beaconToken)',
      registeredAt: now,
      validatedAt: now,
      validatedBy: 'Beacon Proximidad Docente',
    );

    await _local.upsertAttendance(attendance);
    await _local.enqueueSync(
      id: _uuid.v4(),
      entityType: 'attendance',
      entityId: attendance.id,
      operation: 'register_attendance',
      payloadJson: jsonEncode(attendance.toJson()),
    );

    return _tryImmediateAttendanceSync(attendance);
  }

  @override
  Future<List<AttendanceEntity>> getStudentAttendances(String studentId) async {
    await _pullRemoteAttendances(studentId: studentId);
    return _local.getStudentAttendances(studentId);
  }

  @override
  Future<List<AttendanceEntity>> getAllAttendances({String? talkId}) async {
    await _pullRemoteAttendances(talkId: talkId);
    return _local.getAllAttendances(talkId: talkId);
  }

  @override
  Future<AttendanceEntity> validateAttendance({
    required String attendanceId,
    required ValidationStatus decision,
    required String reviewerName,
    String? reviewerNote,
  }) async {
    final existing = await _local.getById(attendanceId);
    if (existing == null) {
      throw const CacheException('Registro de asistencia no encontrado.');
    }

    final now = DateTime.now();
    var updated = AttendanceModel.fromEntity(
      existing.copyWith(
        validationStatus: decision,
        syncStatus: SyncStatus.pendingUpdate,
        reviewerNote: reviewerNote?.trim().isNotEmpty == true
            ? reviewerNote!.trim()
            : (decision == ValidationStatus.approved
                ? 'Comprobante verificado y aprobado.'
                : 'Comprobante observado / rechazado.'),
        validatedAt: now,
        validatedBy: reviewerName,
      ),
    );

    final validationPayload = {
      'validation_status': updated.validationStatus.value,
      'reviewer_note': updated.reviewerNote,
      'validated_at': updated.validatedAt?.toIso8601String(),
      'validated_by': updated.validatedBy,
    };

    await _local.upsertAttendance(updated);
    await _local.enqueueSync(
      id: _uuid.v4(),
      entityType: 'attendance',
      entityId: updated.id,
      operation: 'validate_attendance',
      payloadJson: jsonEncode(validationPayload),
    );

    if (await _networkInfo.isConnected) {
      try {
        await _remote.pushValidation(
          attendanceId: updated.id,
          payload: validationPayload,
        );
        await _local.markAttendanceSynced(updated.id);
        final queue = await _local.getPendingQueue();
        for (final q in queue) {
          if (q.entityId == updated.id &&
              q.operation == 'validate_attendance') {
            await _local.markQueueDone(q.id);
          }
        }
        updated = AttendanceModel.fromEntity(
          updated.copyWith(
            syncStatus: SyncStatus.synced,
            syncedAt: DateTime.now(),
          ),
        );
      } catch (_) {
        // Permanece en cola offline
      }
    }

    return updated;
  }

  @override
  Future<List<SyncQueueItem>> getPendingQueue() => _local.getPendingQueue();

  @override
  Future<int> getPendingQueueCount() => _local.getPendingQueueCount();

  @override
  Future<SyncSummary> syncPendingOperations() async {
    if (!await _networkInfo.isConnected) {
      final pendingCount = await _local.getPendingQueueCount();
      return SyncSummary(
        processed: 0,
        succeeded: 0,
        failed: pendingCount,
        pulledTalks: 0,
        message:
            'Modo Offline activo. $pendingCount operación(es) guardada(s) en SQLite esperando señal.',
      );
    }

    final pending = await _local.getPendingQueue();
    var succeeded = 0;
    var failed = 0;

    for (final item in pending) {
      try {
        final payload = jsonDecode(item.payloadJson) as Map<String, dynamic>;
        switch (item.operation) {
          case 'register_attendance':
            await _remote.syncAttendance(payload);
            await _local.markAttendanceSynced(item.entityId);
          case 'validate_attendance':
            await _remote.pushValidation(
              attendanceId: item.entityId,
              payload: payload,
            );
            await _local.markAttendanceSynced(item.entityId);
          case 'upsert_talk':
            final talkModel = TalkModel.fromJson(payload);
            await _talkRemote.pushTalk(talkModel, isUpdate: true);
            await _local.markTalkSynced(item.entityId);
        }
        await _local.markQueueDone(item.id);
        succeeded++;
      } catch (e) {
        await _local.markQueueFailed(
          queueId: item.id,
          attempts: item.attempts + 1,
          error: e.toString(),
        );
        failed++;
      }
    }

    var pulledTalks = 0;
    try {
      pulledTalks = await _talkRepository.syncWithRemote();
    } catch (_) {
      // No interrumpir el resumen si falla el pull remoto
    }

    await _pullRemoteAttendances();

    final msg = pending.isEmpty && pulledTalks == 0
        ? 'Todo está sincronizado con el servidor REST.'
        : 'Sincronización completada: $succeeded subida(s), $pulledTalks charla(s) nueva(s)${failed > 0 ? ', $failed con error' : ''}.';

    return SyncSummary(
      processed: pending.length,
      succeeded: succeeded,
      failed: failed,
      pulledTalks: pulledTalks,
      message: msg,
    );
  }

  Future<void> _pullRemoteAttendances({
    String? studentId,
    String? talkId,
  }) async {
    if (!await _networkInfo.isConnected) return;
    try {
      final remoteRecords = await _remote.fetchAttendances(
        studentId: studentId,
        talkId: talkId,
      );
      for (final rec in remoteRecords) {
        final remoteModel = rec.model;
        final local = await _local.getById(remoteModel.id);
        if (local != null && local.syncStatus.isPending) {
          continue;
        }
        String? localProofPath = local?.proofPath;
        if (localProofPath == null &&
            rec.proofBase64 != null &&
            remoteModel.proofName != null) {
          localProofPath = await _local.persistProofBase64(
            base64Data: rec.proofBase64!,
            attendanceId: remoteModel.id,
            fileName: remoteModel.proofName!,
          );
        }
        await _local.upsertAttendance(
          AttendanceModel.fromEntity(
            remoteModel.copyWith(proofPath: localProofPath),
          ),
        );
      }
    } catch (_) {
      // Silencioso si no hay red o el servidor no responde
    }
  }

  Future<AttendanceEntity> _tryImmediateAttendanceSync(
    AttendanceModel attendance, {
    Map<String, dynamic>? customPayload,
  }) async {
    if (!await _networkInfo.isConnected) {
      return attendance;
    }
    try {
      await _remote.syncAttendance(customPayload ?? attendance.toJson());
      await _local.markAttendanceSynced(attendance.id);
      final queue = await _local.getPendingQueue();
      for (final q in queue) {
        if (q.entityId == attendance.id &&
            q.operation == 'register_attendance') {
          await _local.markQueueDone(q.id);
        }
      }
      return attendance.copyWith(
        syncStatus: SyncStatus.synced,
        syncedAt: DateTime.now(),
      );
    } catch (_) {
      return attendance;
    }
  }
}

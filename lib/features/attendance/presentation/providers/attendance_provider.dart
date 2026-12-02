import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/attendance_entity.dart';
import '../../domain/usecases/attendance_usecases.dart';
import 'sync_provider.dart';

class AttendanceState {
  const AttendanceState({
    this.records = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<AttendanceEntity> records;
  final bool isLoading;
  final String? errorMessage;

  double get approvedHours => records
      .where((r) => r.validationStatus == ValidationStatus.approved)
      .fold(0.0, (sum, r) => sum + r.talkHours);

  double get pendingHours => records
      .where((r) => r.validationStatus == ValidationStatus.pending)
      .fold(0.0, (sum, r) => sum + r.talkHours);

  int get approvedCount => records
      .where((r) => r.validationStatus == ValidationStatus.approved)
      .length;

  int get pendingValidationCount => records
      .where((r) => r.validationStatus == ValidationStatus.pending)
      .length;

  int get pendingSyncCount =>
      records.where((r) => r.syncStatus.isPending).length;

  AttendanceEntity? findForTalk(String talkId) {
    for (final r in records) {
      if (r.talkId == talkId) return r;
    }
    return null;
  }

  AttendanceState copyWith({
    List<AttendanceEntity>? records,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AttendanceState(
      records: records ?? this.records,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class StudentAttendanceNotifier extends Notifier<AttendanceState> {
  @override
  AttendanceState build() {
    final user = ref.watch(authProvider).user;
    ref.listen(syncProvider.select((s) => s.lastSyncAt), (_, _) {
      final activeUser = ref.read(authProvider).user;
      if (activeUser != null && activeUser.isStudent) {
        loadStudentHistory(activeUser.id);
      }
    });
    if (user != null && user.isStudent) {
      Future.microtask(() => loadStudentHistory(user.id));
    }
    return const AttendanceState();
  }

  Future<void> loadStudentHistory(String studentId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(attendanceRepositoryProvider);
      final items = await GetStudentAttendancesUseCase(repo)(studentId);
      state = state.copyWith(records: items, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error cargando historial: $e',
      );
    }
  }

  Future<AttendanceEntity> registerQr(String rawQrToken) async {
    final user = ref.read(authProvider).user;
    if (user == null) {
      throw StateError('Debes iniciar sesión para registrar asistencia.');
    }
    final repo = ref.read(attendanceRepositoryProvider);
    final created = await RegisterQrAttendanceUseCase(repo)(
      rawQrToken: rawQrToken,
      studentId: user.id,
      studentCode: user.universityCode,
      studentName: user.fullName,
    );
    await loadStudentHistory(user.id);
    await ref.read(syncProvider.notifier).refreshQueue();
    return created;
  }

  Future<AttendanceEntity> registerProof({
    required String talkId,
    required String sourceFilePath,
    required String fileName,
    required String proofType,
    String? studentNote,
  }) async {
    final user = ref.read(authProvider).user;
    if (user == null) {
      throw StateError('Debes iniciar sesión para subir comprobante.');
    }
    final repo = ref.read(attendanceRepositoryProvider);
    final created = await RegisterProofAttendanceUseCase(repo)(
      talkId: talkId,
      studentId: user.id,
      studentCode: user.universityCode,
      studentName: user.fullName,
      sourceFilePath: sourceFilePath,
      fileName: fileName,
      proofType: proofType,
      studentNote: studentNote,
    );
    await loadStudentHistory(user.id);
    await ref.read(syncProvider.notifier).refreshQueue();
    return created;
  }

  Future<AttendanceEntity> registerNearby({
    required String talkId,
    required String beaconToken,
  }) async {
    final user = ref.read(authProvider).user;
    if (user == null) {
      throw StateError('Debes iniciar sesión para registrar asistencia.');
    }
    final repo = ref.read(attendanceRepositoryProvider);
    final created = await RegisterNearbyAttendanceUseCase(repo)(
      talkId: talkId,
      beaconToken: beaconToken,
      studentId: user.id,
      studentCode: user.universityCode,
      studentName: user.fullName,
    );
    await loadStudentHistory(user.id);
    await ref.read(syncProvider.notifier).refreshQueue();
    return created;
  }
}

final studentAttendanceProvider =
    NotifierProvider<StudentAttendanceNotifier, AttendanceState>(
  StudentAttendanceNotifier.new,
);

/// Provider para reportes y validación de comprobantes en rol Docente/Admin.
class AdminAttendanceNotifier extends Notifier<AttendanceState> {
  String? _lastTalkIdFilter;

  @override
  AttendanceState build() {
    ref.listen(syncProvider.select((s) => s.lastSyncAt), (_, _) {
      loadAll(talkId: _lastTalkIdFilter);
    });
    Future.microtask(() => loadAll());
    return const AttendanceState(isLoading: true);
  }

  Future<void> loadAll({String? talkId}) async {
    _lastTalkIdFilter = talkId;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(attendanceRepositoryProvider);
      final items = await GetAllAttendancesUseCase(repo)(talkId: talkId);
      state = state.copyWith(records: items, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error cargando reporte de asistentes: $e',
      );
    }
  }

  Future<void> validateProof({
    required String attendanceId,
    required ValidationStatus decision,
    String? reviewerNote,
    String? activeTalkFilter,
  }) async {
    final reviewer = ref.read(authProvider).user?.fullName ?? 'Docente UNSAAC';
    final repo = ref.read(attendanceRepositoryProvider);
    await ValidateAttendanceUseCase(repo)(
      attendanceId: attendanceId,
      decision: decision,
      reviewerName: reviewer,
      reviewerNote: reviewerNote,
    );
    await loadAll(talkId: activeTalkFilter);
    await ref.read(syncProvider.notifier).refreshQueue();
  }
}

final adminAttendanceProvider =
    NotifierProvider<AdminAttendanceNotifier, AttendanceState>(
  AdminAttendanceNotifier.new,
);

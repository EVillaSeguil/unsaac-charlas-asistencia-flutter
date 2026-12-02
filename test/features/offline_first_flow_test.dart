import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:unsaac_charlas_asistencia/core/database/app_database.dart';
import 'package:unsaac_charlas_asistencia/core/errors/exceptions.dart';
import 'package:unsaac_charlas_asistencia/core/network/api_client.dart';
import 'package:unsaac_charlas_asistencia/core/network/mock_api_server.dart';
import 'package:unsaac_charlas_asistencia/core/network/network_info.dart';
import 'package:unsaac_charlas_asistencia/core/utils/qr_token_service.dart';
import 'package:unsaac_charlas_asistencia/features/attendance/data/datasources/attendance_local_datasource.dart';
import 'package:unsaac_charlas_asistencia/features/attendance/data/datasources/attendance_remote_datasource.dart';
import 'package:unsaac_charlas_asistencia/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:unsaac_charlas_asistencia/features/attendance/domain/entities/attendance_entity.dart';
import 'package:unsaac_charlas_asistencia/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:unsaac_charlas_asistencia/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:unsaac_charlas_asistencia/features/talks/data/datasources/talk_local_datasource.dart';
import 'package:unsaac_charlas_asistencia/features/talks/data/datasources/talk_remote_datasource.dart';
import 'package:unsaac_charlas_asistencia/features/talks/data/repositories/talk_repository_impl.dart';
import 'package:unsaac_charlas_asistencia/features/talks/domain/entities/talk_filter.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Flujo integral Offline-First con SQLite y cola de sincronización', () {
    late AppDatabase db;
    late NetworkInfo networkInfo;
    late MockApiServer mockServer;
    late AuthRepositoryImpl authRepo;
    late TalkRepositoryImpl talkRepo;
    late AttendanceRepositoryImpl attendanceRepo;
    late QrTokenService qrService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      db = await AppDatabase.openInMemory();
      networkInfo = NetworkInfo(
        platformConnectionChecker: () async => true,
        platformConnectionStream: const Stream.empty(),
      )..setSimulatedOffline(true);
      mockServer = MockApiServer();
      final apiClient = ApiClient(
        networkInfo: networkInfo,
        mockServer: mockServer,
        prefs: prefs,
      );
      await apiClient.setBaseUrl('http://127.0.0.1:59999/v1');
      qrService = QrTokenService();

      authRepo = AuthRepositoryImpl(
        AuthLocalDataSource(database: db, prefs: prefs),
      );
      final talkLocal = TalkLocalDataSource(
        database: db,
        mockApiServer: mockServer,
      );
      final talkRemote = TalkRemoteDataSource(apiClient);
      talkRepo = TalkRepositoryImpl(
        localDataSource: talkLocal,
        remoteDataSource: talkRemote,
        networkInfo: networkInfo,
        database: db,
      );
      attendanceRepo = AttendanceRepositoryImpl(
        localDataSource: AttendanceLocalDataSource(database: db),
        remoteDataSource: AttendanceRemoteDataSource(apiClient),
        talkLocalDataSource: talkLocal,
        talkRemoteDataSource: talkRemote,
        talkRepository: talkRepo,
        networkInfo: networkInfo,
        qrTokenService: qrService,
      );

      final csvContent = File('assets/charlas_cc_unsaac.csv').readAsStringSync();
      await talkRepo.importFromCsvContent(csvContent);
    });

    tearDown(() async {
      networkInfo.dispose();
      await db.close();
    });

    test('registra asistencia QR sin red, encola en SQLite y sincroniza al reconectar', () async {
      final student = await authRepo.registerStudent(
        fullName: 'Lucía Fernández Baca',
        universityCode: '220145',
        email: '220145@unsaac.edu.pe',
        school: 'Ing. Informática y de Sistemas',
        semester: 'IX Semestre',
        password: 'clave123',
      );

      // Filtrado del catálogo en SQLite
      final aiTalks = await talkRepo.getTalks(
        filter: const TalkFilter(area: 'Inteligencia Artificial'),
      );
      expect(aiTalks.length, 3);

      // Docente emite QR y estudiante escanea en el Paraninfo SIN CONEXIÓN
      final qr = qrService.generateToken(talkId: 'CC-2026-001');
      final offlineAtt = await attendanceRepo.registerQrAttendance(
        rawQrToken: qr.toJsonString(),
        studentId: student.id,
        studentCode: student.universityCode,
        studentName: student.fullName,
      );

      expect(offlineAtt.validationStatus, ValidationStatus.approved);
      expect(offlineAtt.syncStatus, SyncStatus.pendingCreate);
      expect(await attendanceRepo.getPendingQueueCount(), greaterThan(0));

      // No permite duplicados para la misma charla
      expect(
        () => attendanceRepo.registerQrAttendance(
          rawQrToken: qr.toCompactCode(),
          studentId: student.id,
          studentCode: student.universityCode,
          studentName: student.fullName,
        ),
        throwsA(isA<QrException>()),
      );

      // Se restaura la conexión a Internet -> sincronización automática/manual
      networkInfo.setSimulatedOffline(false);
      final summary = await attendanceRepo.syncPendingOperations();

      expect(summary.failed, 0);
      expect(summary.succeeded, greaterThanOrEqualTo(1));
      expect(summary.pulledTalks, greaterThanOrEqualTo(1));
      expect(await attendanceRepo.getPendingQueueCount(), 0);

      final history = await attendanceRepo.getStudentAttendances(student.id);
      expect(history.length, 1);
      expect(history.first.syncStatus, SyncStatus.synced);

      // Verifica que se descargó la charla publicada por REST
      final remoteTalk = await talkRepo.getTalkById('CC-2026-API-013');
      expect(remoteTalk, isNotNull);
    });

    test('permite subir comprobante en contingencia y validarlo como docente', () async {
      final student = await authRepo.login(
        identifier: '204512',
        password: '123456',
      );
      final tempDir = Directory.systemTemp.createTempSync('unsaac_proof_test');
      final fakePdf = File('${tempDir.path}/resumen_charla.pdf')
        ..writeAsBytesSync([0x25, 0x50, 0x44, 0x46]);

      final pendingProof = await attendanceRepo.registerProofAttendance(
        talkId: 'CC-2026-002',
        studentId: student.id,
        studentCode: student.universityCode,
        studentName: student.fullName,
        sourceFilePath: fakePdf.path,
        fileName: 'resumen_charla.pdf',
        proofType: 'pdf',
        studentNote: 'Asistencia presencial sin batería para QR',
      );

      expect(pendingProof.validationStatus, ValidationStatus.pending);
      expect(pendingProof.method, AttendanceMethod.proof);

      // Docente aprueba el comprobante incluso antes de recuperar red
      final validated = await attendanceRepo.validateAttendance(
        attendanceId: pendingProof.id,
        decision: ValidationStatus.approved,
        reviewerName: 'Dr. Carlos Quispe Condori',
        reviewerNote: 'Resumen validado correctamente.',
      );

      expect(validated.validationStatus, ValidationStatus.approved);
      expect(validated.reviewerNote, 'Resumen validado correctamente.');

      // Al recuperar conexión, todo se sincroniza sin errores
      networkInfo.setSimulatedOffline(false);
      final summary = await attendanceRepo.syncPendingOperations();
      expect(summary.failed, 0);
      expect(await attendanceRepo.getPendingQueueCount(), 0);

      tempDir.deleteSync(recursive: true);
    });
  });
}

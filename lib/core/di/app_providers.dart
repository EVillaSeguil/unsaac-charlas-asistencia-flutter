import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/attendance/data/datasources/attendance_local_datasource.dart';
import '../../features/attendance/data/datasources/attendance_remote_datasource.dart';
import '../../features/attendance/data/repositories/attendance_repository_impl.dart';
import '../../features/attendance/domain/repositories/attendance_repository.dart';
import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/talks/data/datasources/talk_local_datasource.dart';
import '../../features/talks/data/datasources/talk_remote_datasource.dart';
import '../../features/talks/data/repositories/talk_repository_impl.dart';
import '../../features/talks/domain/repositories/talk_repository.dart';
import '../database/app_database.dart';
import '../network/api_client.dart';
import '../network/mock_api_server.dart';
import '../network/network_info.dart';
import '../services/nearby_broadcast_service.dart';
import '../utils/qr_token_service.dart';

/// Providers de infraestructura inyectados en [ProviderScope] al iniciar la app.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('appDatabaseProvider debe inicializarse en main.dart');
});

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider debe inicializarse en main.dart',
  );
});

final networkInfoProvider = Provider<NetworkInfo>((ref) {
  final info = NetworkInfo();
  ref.onDispose(info.dispose);
  return info;
});

final mockApiServerProvider = Provider<MockApiServer>((ref) {
  return MockApiServer();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    networkInfo: ref.watch(networkInfoProvider),
    mockServer: ref.watch(mockApiServerProvider),
    prefs: ref.watch(sharedPreferencesProvider),
  );
  ref.onDispose(client.dispose);
  return client;
});

final qrTokenServiceProvider = Provider<QrTokenService>((ref) {
  return QrTokenService();
});

final nearbyBroadcastServiceProvider = Provider<NearbyBroadcastService>((ref) {
  final service = NearbyBroadcastService();
  ref.onDispose(service.dispose);
  return service;
});

// DataSources
final authLocalDataSourceProvider = Provider<AuthLocalDataSource>((ref) {
  return AuthLocalDataSource(
    database: ref.watch(appDatabaseProvider),
    prefs: ref.watch(sharedPreferencesProvider),
  );
});

final talkLocalDataSourceProvider = Provider<TalkLocalDataSource>((ref) {
  return TalkLocalDataSource(
    database: ref.watch(appDatabaseProvider),
    mockApiServer: ref.watch(mockApiServerProvider),
  );
});

final talkRemoteDataSourceProvider = Provider<TalkRemoteDataSource>((ref) {
  return TalkRemoteDataSource(ref.watch(apiClientProvider));
});

final attendanceLocalDataSourceProvider =
    Provider<AttendanceLocalDataSource>((ref) {
  return AttendanceLocalDataSource(database: ref.watch(appDatabaseProvider));
});

final attendanceRemoteDataSourceProvider =
    Provider<AttendanceRemoteDataSource>((ref) {
  return AttendanceRemoteDataSource(ref.watch(apiClientProvider));
});

// Repositories
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(ref.watch(authLocalDataSourceProvider));
});

final talkRepositoryProvider = Provider<TalkRepository>((ref) {
  return TalkRepositoryImpl(
    localDataSource: ref.watch(talkLocalDataSourceProvider),
    remoteDataSource: ref.watch(talkRemoteDataSourceProvider),
    networkInfo: ref.watch(networkInfoProvider),
    database: ref.watch(appDatabaseProvider),
  );
});

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepositoryImpl(
    localDataSource: ref.watch(attendanceLocalDataSourceProvider),
    remoteDataSource: ref.watch(attendanceRemoteDataSourceProvider),
    talkLocalDataSource: ref.watch(talkLocalDataSourceProvider),
    talkRemoteDataSource: ref.watch(talkRemoteDataSourceProvider),
    talkRepository: ref.watch(talkRepositoryProvider),
    networkInfo: ref.watch(networkInfoProvider),
    qrTokenService: ref.watch(qrTokenServiceProvider),
  );
});

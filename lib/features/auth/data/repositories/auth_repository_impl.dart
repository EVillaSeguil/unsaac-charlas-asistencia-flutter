import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._localDataSource);

  final AuthLocalDataSource _localDataSource;

  @override
  Future<UserEntity?> getCurrentUser() => _localDataSource.getCurrentUser();

  @override
  Future<UserEntity> login({
    required String identifier,
    required String password,
  }) {
    return _localDataSource.login(
      identifier: identifier,
      password: password,
    );
  }

  @override
  Future<UserEntity> registerStudent({
    required String fullName,
    required String universityCode,
    required String email,
    required String school,
    required String semester,
    required String password,
  }) {
    return _localDataSource.registerStudent(
      fullName: fullName,
      universityCode: universityCode,
      email: email,
      school: school,
      semester: semester,
      password: password,
    );
  }

  @override
  Future<void> logout() => _localDataSource.logout();
}

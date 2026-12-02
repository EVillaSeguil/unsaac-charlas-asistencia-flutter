import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<UserEntity?> getCurrentUser();

  Future<UserEntity> login({
    required String identifier,
    required String password,
  });

  Future<UserEntity> registerStudent({
    required String fullName,
    required String universityCode,
    required String email,
    required String school,
    required String semester,
    required String password,
  });

  Future<void> logout();
}

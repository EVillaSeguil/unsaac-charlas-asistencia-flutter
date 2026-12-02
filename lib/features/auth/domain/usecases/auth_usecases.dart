import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class LoginUseCase {
  const LoginUseCase(this._repository);

  final AuthRepository _repository;

  Future<UserEntity> call({
    required String identifier,
    required String password,
  }) {
    return _repository.login(identifier: identifier, password: password);
  }
}

class RegisterStudentUseCase {
  const RegisterStudentUseCase(this._repository);

  final AuthRepository _repository;

  Future<UserEntity> call({
    required String fullName,
    required String universityCode,
    required String email,
    required String school,
    required String semester,
    required String password,
  }) {
    return _repository.registerStudent(
      fullName: fullName,
      universityCode: universityCode,
      email: email,
      school: school,
      semester: semester,
      password: password,
    );
  }
}

class GetCurrentUserUseCase {
  const GetCurrentUserUseCase(this._repository);

  final AuthRepository _repository;

  Future<UserEntity?> call() => _repository.getCurrentUser();
}

class LogoutUseCase {
  const LogoutUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call() => _repository.logout();
}

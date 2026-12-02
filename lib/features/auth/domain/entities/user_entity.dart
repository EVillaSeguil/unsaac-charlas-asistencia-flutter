/// Roles soportados por el sistema de control de asistencia.
enum UserRole {
  admin('admin', 'Administrador / Docente'),
  student('student', 'Estudiante de Pregrado');

  const UserRole(this.value, this.label);

  final String value;
  final String label;

  static UserRole fromValue(String raw) {
    return UserRole.values.firstWhere(
      (r) => r.value == raw,
      orElse: () => UserRole.student,
    );
  }
}

/// Entidad de usuario autenticado (Docente/Ponente o Estudiante).
class UserEntity {
  const UserEntity({
    required this.id,
    required this.role,
    required this.fullName,
    required this.email,
    required this.universityCode,
    required this.school,
    required this.semester,
    required this.passwordHash,
    required this.createdAt,
  });

  final String id;
  final UserRole role;
  final String fullName;
  final String email;
  final String universityCode;
  final String school;
  final String semester;
  final String passwordHash;
  final DateTime createdAt;

  bool get isAdmin => role == UserRole.admin;
  bool get isStudent => role == UserRole.student;
}

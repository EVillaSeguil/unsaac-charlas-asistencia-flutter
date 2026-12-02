import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.role,
    required super.fullName,
    required super.email,
    required super.universityCode,
    required super.school,
    required super.semester,
    required super.passwordHash,
    required super.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as String,
      role: UserRole.fromValue(map['role'] as String),
      fullName: map['full_name'] as String,
      email: map['email'] as String,
      universityCode: map['university_code'] as String,
      school: map['school'] as String,
      semester: map['semester'] as String,
      passwordHash: map['password_hash'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'role': role.value,
      'full_name': fullName,
      'email': email,
      'university_code': universityCode,
      'school': school,
      'semester': semester,
      'password_hash': passwordHash,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

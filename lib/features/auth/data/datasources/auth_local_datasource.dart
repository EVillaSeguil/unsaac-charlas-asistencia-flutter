import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/utils/security_utils.dart';
import '../../domain/entities/user_entity.dart';
import '../models/user_model.dart';

class AuthLocalDataSource {
  AuthLocalDataSource({
    required AppDatabase database,
    required this._prefs,
  }) : _db = database.raw;

  static const _sessionUserIdKey = 'active_session_user_id';
  static const _uuid = Uuid();

  final Database _db;
  final SharedPreferences _prefs;

  Future<UserModel?> getCurrentUser() async {
    final userId = _prefs.getString(_sessionUserIdKey);
    if (userId == null || userId.isEmpty) return null;

    final rows = await _db.query(
      'users',
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) {
      await _prefs.remove(_sessionUserIdKey);
      return null;
    }
    return UserModel.fromMap(rows.first);
  }

  Future<UserModel> login({
    required String identifier,
    required String password,
  }) async {
    final normalized = identifier.trim().toLowerCase();
    final rows = await _db.query(
      'users',
      where: 'LOWER(email) = ? OR LOWER(university_code) = ?',
      whereArgs: [normalized, normalized],
      limit: 1,
    );

    if (rows.isEmpty) {
      throw const AuthException(
        'No existe una cuenta con ese código universitario o correo.',
      );
    }

    final user = UserModel.fromMap(rows.first);
    if (!SecurityUtils.verifyPassword(password, user.passwordHash)) {
      throw const AuthException('Contraseña incorrecta.');
    }

    await _prefs.setString(_sessionUserIdKey, user.id);
    return user;
  }

  Future<UserModel> registerStudent({
    required String fullName,
    required String universityCode,
    required String email,
    required String school,
    required String semester,
    required String password,
  }) async {
    final cleanCode = universityCode.trim();
    final cleanEmail = email.trim().toLowerCase();

    final existing = await _db.query(
      'users',
      where: 'LOWER(university_code) = ? OR LOWER(email) = ?',
      whereArgs: [cleanCode.toLowerCase(), cleanEmail],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      throw const AuthException(
        'Ya existe un estudiante registrado con ese código o correo.',
      );
    }

    final user = UserModel(
      id: 'USR-EST-${_uuid.v4().substring(0, 8)}',
      role: UserRole.student,
      fullName: fullName.trim(),
      email: cleanEmail,
      universityCode: cleanCode,
      school: school.trim(),
      semester: semester.trim(),
      passwordHash: SecurityUtils.hashPassword(password),
      createdAt: DateTime.now(),
    );

    await _db.insert('users', user.toMap());
    await _prefs.setString(_sessionUserIdKey, user.id);
    return user;
  }

  Future<void> logout() async {
    await _prefs.remove(_sessionUserIdKey);
  }
}

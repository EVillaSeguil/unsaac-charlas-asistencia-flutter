import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/utils/security_utils.dart';

/// Base de datos SQLite local para arquitectura Offline-First.
/// Almacena usuarios, charlas, asistencias y cola transaccional de sincronización.
class AppDatabase {
  AppDatabase._(this._database);

  static const int _version = 1;
  static const String _dbName = 'unsaac_charlas_offline.db';

  final Database _database;

  Database get raw => _database;

  static Future<AppDatabase> open({String? customPath}) async {
    final dbPath = customPath ?? p.join(await getDatabasesPath(), _dbName);
    final db = await openDatabase(
      dbPath,
      version: _version,
      onCreate: _onCreate,
    );
    await _seedDefaultUsers(db);
    return AppDatabase._(db);
  }

  /// Constructor para pruebas unitarias con base de datos en memoria o temporal.
  static Future<AppDatabase> openInMemory() async {
    final db = await openDatabase(
      inMemoryDatabasePath,
      version: _version,
      onCreate: _onCreate,
    );
    await _seedDefaultUsers(db);
    return AppDatabase._(db);
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        role TEXT NOT NULL,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        university_code TEXT NOT NULL UNIQUE,
        school TEXT NOT NULL,
        semester TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE talks (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        speaker TEXT NOT NULL,
        speaker_degree TEXT NOT NULL,
        area TEXT NOT NULL,
        date TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        duration_hours REAL NOT NULL,
        location TEXT NOT NULL,
        capacity INTEGER NOT NULL,
        modality TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL,
        source TEXT NOT NULL DEFAULT 'csv'
      )
    ''');

    await db.execute('''
      CREATE TABLE attendances (
        id TEXT PRIMARY KEY,
        talk_id TEXT NOT NULL,
        talk_title TEXT NOT NULL,
        talk_area TEXT NOT NULL,
        talk_hours REAL NOT NULL,
        student_id TEXT NOT NULL,
        student_code TEXT NOT NULL,
        student_name TEXT NOT NULL,
        method TEXT NOT NULL,
        validation_status TEXT NOT NULL,
        sync_status TEXT NOT NULL,
        qr_token TEXT,
        proof_path TEXT,
        proof_name TEXT,
        proof_type TEXT,
        student_note TEXT,
        reviewer_note TEXT,
        registered_at TEXT NOT NULL,
        validated_at TEXT,
        validated_by TEXT,
        synced_at TEXT,
        UNIQUE(talk_id, student_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_queue (
        id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        attempts INTEGER NOT NULL DEFAULT 0,
        last_error TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_talks_date_area ON talks(date, area)',
    );
    await db.execute(
      'CREATE INDEX idx_att_student ON attendances(student_id)',
    );
    await db.execute(
      'CREATE INDEX idx_att_talk ON attendances(talk_id)',
    );
    await db.execute(
      'CREATE INDEX idx_sync_queue_status ON sync_queue(status)',
    );
  }

  static Future<void> _seedDefaultUsers(Database db) async {
    final now = DateTime.now().toIso8601String();
    final defaults = [
      {
        'id': 'USR-DOC-001',
        'role': 'admin',
        'full_name': 'Dr. Carlos Quispe Condori',
        'email': 'docente@unsaac.edu.pe',
        'university_code': 'DOC001',
        'school': 'Ing. Informática y de Sistemas',
        'semester': 'Docente / Ponente',
        'password_hash': SecurityUtils.hashPassword('docente123'),
        'created_at': now,
      },
      {
        'id': 'USR-EST-204512',
        'role': 'student',
        'full_name': 'Andrea Lucía Huamán Quispe',
        'email': '204512@unsaac.edu.pe',
        'university_code': '204512',
        'school': 'Ing. Informática y de Sistemas',
        'semester': 'X Semestre',
        'password_hash': SecurityUtils.hashPassword('123456'),
        'created_at': now,
      },
      {
        'id': 'USR-EST-211089',
        'role': 'student',
        'full_name': 'Mateo Sebastián Condori Ccahuana',
        'email': '211089@unsaac.edu.pe',
        'university_code': '211089',
        'school': 'Ing. Informática y de Sistemas',
        'semester': 'VIII Semestre',
        'password_hash': SecurityUtils.hashPassword('123456'),
        'created_at': now,
      },
    ];

    for (final user in defaults) {
      await db.insert(
        'users',
        user,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<void> close() => _database.close();
}

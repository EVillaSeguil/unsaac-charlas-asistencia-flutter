import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/mock_api_server.dart';
import '../../../../core/utils/csv_parser.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../domain/entities/talk_filter.dart';
import '../models/talk_model.dart';

class TalkLocalDataSource {
  TalkLocalDataSource({
    required AppDatabase database,
    required this._mockApiServer,
  }) : _db = database.raw;

  final Database _db;
  final MockApiServer _mockApiServer;

  Future<bool> hasAnyTalk() async {
    final res = await _db.rawQuery('SELECT COUNT(*) as c FROM talks');
    final count = (res.first['c'] as num?)?.toInt() ?? 0;
    return count > 0;
  }

  Future<void> seedFromAssetCsvIfEmpty() async {
    if (await hasAnyTalk()) {
      final existing = await getTalks();
      _mockApiServer.seedInitialTalks(
        existing.map((e) => e.toJson()).toList(),
      );
      return;
    }
    final rawCsv = await rootBundle.loadString(AppConfig.initialTalksCsvAsset);
    final parsed = TalkCsvParser.parse(rawCsv);
    final models = parsed.talks.map(TalkModel.fromEntity).toList();
    await upsertMany(models);
    _mockApiServer.seedInitialTalks(models.map((e) => e.toJson()).toList());
  }

  Future<List<TalkModel>> getTalks({TalkFilter? filter}) async {
    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (filter != null) {
      if (filter.query.trim().isNotEmpty) {
        final q = '%${filter.query.trim().toLowerCase()}%';
        whereClauses.add(
          '(LOWER(title) LIKE ? OR LOWER(speaker) LIKE ? OR LOWER(area) LIKE ? OR LOWER(location) LIKE ?)',
        );
        whereArgs.addAll([q, q, q, q]);
      }
      if (filter.area != null && filter.area!.isNotEmpty) {
        whereClauses.add('area = ?');
        whereArgs.add(filter.area);
      }
      if (filter.speaker != null && filter.speaker!.isNotEmpty) {
        whereClauses.add('speaker = ?');
        whereArgs.add(filter.speaker);
      }
      if (filter.date != null) {
        whereClauses.add('date = ?');
        whereArgs.add(DateFormatter.toIsoDate(filter.date!));
      }
    }

    final rows = await _db.query(
      'talks',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'date ASC, start_time ASC',
    );
    return rows.map(TalkModel.fromDbMap).toList();
  }

  Future<TalkModel?> getTalkById(String talkId) async {
    final rows = await _db.query(
      'talks',
      where: 'id = ?',
      whereArgs: [talkId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return TalkModel.fromDbMap(rows.first);
  }

  Future<void> upsertTalk(TalkModel talk) async {
    await _db.insert(
      'talks',
      talk.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertMany(List<TalkModel> talks) async {
    await _db.transaction((txn) async {
      for (final talk in talks) {
        await txn.insert(
          'talks',
          talk.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}

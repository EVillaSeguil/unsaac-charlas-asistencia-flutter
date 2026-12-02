import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/utils/csv_parser.dart';
import '../../domain/entities/talk_entity.dart';
import '../../domain/entities/talk_filter.dart';
import '../../domain/repositories/talk_repository.dart';
import '../datasources/talk_local_datasource.dart';
import '../datasources/talk_remote_datasource.dart';
import '../models/talk_model.dart';

class TalkRepositoryImpl implements TalkRepository {
  TalkRepositoryImpl({
    required TalkLocalDataSource localDataSource,
    required TalkRemoteDataSource remoteDataSource,
    required this._networkInfo,
    required AppDatabase database,
  })  : _local = localDataSource,
        _remote = remoteDataSource,
        _db = database.raw;

  static const _uuid = Uuid();

  final TalkLocalDataSource _local;
  final TalkRemoteDataSource _remote;
  final NetworkInfo _networkInfo;
  final Database _db;

  @override
  Future<void> ensureInitialCatalogLoaded() async {
    await _local.seedFromAssetCsvIfEmpty();
  }

  @override
  Future<List<TalkEntity>> getTalks({TalkFilter? filter}) {
    return _local.getTalks(filter: filter);
  }

  @override
  Future<TalkEntity?> getTalkById(String talkId) {
    return _local.getTalkById(talkId);
  }

  @override
  Future<TalkEntity> saveTalk(TalkEntity talk) async {
    final existing = await _local.getTalkById(talk.id);
    final isUpdate = existing != null;

    var localModel = TalkModel.fromEntity(
      talk.copyWith(
        isSynced: false,
        updatedAt: DateTime.now(),
      ),
    );
    await _local.upsertTalk(localModel);

    if (await _networkInfo.isConnected) {
      try {
        final synced = await _remote.pushTalk(localModel, isUpdate: isUpdate);
        localModel = TalkModel.fromEntity(synced.copyWith(isSynced: true));
        await _local.upsertTalk(localModel);
        return localModel;
      } catch (_) {
        // Fallback a cola offline
      }
    }

    await _enqueueTalkSync(localModel);
    return localModel;
  }

  @override
  Future<BulkCsvImportSummary> importFromCsvContent(String rawCsv) async {
    final parsed = TalkCsvParser.parse(rawCsv);
    var imported = 0;
    var updated = 0;

    final connected = await _networkInfo.isConnected;
    for (final talk in parsed.talks) {
      final existing = await _local.getTalkById(talk.id);
      if (existing == null) {
        imported++;
      } else {
        updated++;
      }

      var model = TalkModel.fromEntity(talk.copyWith(isSynced: false));
      await _local.upsertTalk(model);

      if (connected) {
        try {
          await _remote.pushTalk(model, isUpdate: existing != null);
          model = TalkModel.fromEntity(model.copyWith(isSynced: true));
          await _local.upsertTalk(model);
          continue;
        } catch (_) {
          // Encolar si falla la red
        }
      }
      await _enqueueTalkSync(model);
    }

    return BulkCsvImportSummary(
      importedCount: imported,
      updatedCount: updated,
      errors: parsed.errors,
    );
  }

  @override
  Future<int> syncWithRemote() async {
    if (!await _networkInfo.isConnected) return 0;
    final remoteTalks = await _remote.fetchTalks();
    var mergedCount = 0;

    for (final remote in remoteTalks) {
      final local = await _local.getTalkById(remote.id);
      if (local == null) {
        await _local.upsertTalk(TalkModel.fromEntity(remote.copyWith(isSynced: true)));
        mergedCount++;
      } else if (local.isSynced && remote.updatedAt.isAfter(local.updatedAt)) {
        await _local.upsertTalk(TalkModel.fromEntity(remote.copyWith(isSynced: true)));
        mergedCount++;
      }
    }
    return mergedCount;
  }

  Future<void> _enqueueTalkSync(TalkModel talk) async {
    await _db.delete(
      'sync_queue',
      where: 'entity_type = ? AND entity_id = ? AND status != ?',
      whereArgs: ['talk', talk.id, 'done'],
    );
    await _db.insert('sync_queue', {
      'id': _uuid.v4(),
      'entity_type': 'talk',
      'entity_id': talk.id,
      'operation': 'upsert_talk',
      'payload_json': jsonEncode(talk.toJson()),
      'status': 'pending',
      'attempts': 0,
      'last_error': null,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
}

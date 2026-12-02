import '../entities/talk_entity.dart';
import '../entities/talk_filter.dart';
import '../repositories/talk_repository.dart';

class GetTalksUseCase {
  const GetTalksUseCase(this._repository);

  final TalkRepository _repository;

  Future<List<TalkEntity>> call({TalkFilter? filter}) async {
    await _repository.ensureInitialCatalogLoaded();
    return _repository.getTalks(filter: filter);
  }
}

class SaveTalkUseCase {
  const SaveTalkUseCase(this._repository);

  final TalkRepository _repository;

  Future<TalkEntity> call(TalkEntity talk) => _repository.saveTalk(talk);
}

class ImportTalksCsvUseCase {
  const ImportTalksCsvUseCase(this._repository);

  final TalkRepository _repository;

  Future<BulkCsvImportSummary> call(String rawCsv) =>
      _repository.importFromCsvContent(rawCsv);
}

class SyncTalksUseCase {
  const SyncTalksUseCase(this._repository);

  final TalkRepository _repository;

  Future<int> call() => _repository.syncWithRemote();
}

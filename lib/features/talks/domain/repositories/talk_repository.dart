import '../entities/talk_entity.dart';
import '../entities/talk_filter.dart';

/// Resultado de importación masiva desde CSV.
class BulkCsvImportSummary {
  const BulkCsvImportSummary({
    required this.importedCount,
    required this.updatedCount,
    required this.errors,
  });

  final int importedCount;
  final int updatedCount;
  final List<String> errors;
}

abstract class TalkRepository {
  Future<void> ensureInitialCatalogLoaded();

  Future<List<TalkEntity>> getTalks({TalkFilter? filter});

  Future<TalkEntity?> getTalkById(String talkId);

  Future<TalkEntity> saveTalk(TalkEntity talk);

  Future<BulkCsvImportSummary> importFromCsvContent(String rawCsv);

  Future<int> syncWithRemote();
}

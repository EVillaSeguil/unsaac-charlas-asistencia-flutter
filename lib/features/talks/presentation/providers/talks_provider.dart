import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_providers.dart';
import '../../domain/entities/talk_entity.dart';
import '../../domain/entities/talk_filter.dart';
import '../../domain/repositories/talk_repository.dart';
import '../../domain/usecases/talk_usecases.dart';

class TalksState {
  const TalksState({
    this.talks = const [],
    this.allTalksForFacets = const [],
    this.filter = const TalkFilter(),
    this.isLoading = false,
    this.isSyncingRemote = false,
    this.errorMessage,
  });

  final List<TalkEntity> talks;
  final List<TalkEntity> allTalksForFacets;
  final TalkFilter filter;
  final bool isLoading;
  final bool isSyncingRemote;
  final String? errorMessage;

  List<String> get availableAreas {
    final set = allTalksForFacets.map((t) => t.area).toSet().toList()..sort();
    return set;
  }

  List<String> get availableSpeakers {
    final set = allTalksForFacets.map((t) => t.speaker).toSet().toList()
      ..sort();
    return set;
  }

  TalksState copyWith({
    List<TalkEntity>? talks,
    List<TalkEntity>? allTalksForFacets,
    TalkFilter? filter,
    bool? isLoading,
    bool? isSyncingRemote,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TalksState(
      talks: talks ?? this.talks,
      allTalksForFacets: allTalksForFacets ?? this.allTalksForFacets,
      filter: filter ?? this.filter,
      isLoading: isLoading ?? this.isLoading,
      isSyncingRemote: isSyncingRemote ?? this.isSyncingRemote,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class TalksNotifier extends Notifier<TalksState> {
  late final GetTalksUseCase _getTalks;
  late final SaveTalkUseCase _saveTalk;
  late final ImportTalksCsvUseCase _importCsv;
  late final SyncTalksUseCase _syncTalks;

  @override
  TalksState build() {
    final repo = ref.watch(talkRepositoryProvider);
    _getTalks = GetTalksUseCase(repo);
    _saveTalk = SaveTalkUseCase(repo);
    _importCsv = ImportTalksCsvUseCase(repo);
    _syncTalks = SyncTalksUseCase(repo);

    Future.microtask(loadInitial);
    return const TalksState(isLoading: true);
  }

  Future<void> loadInitial() async {
    await refreshTalks();
    // Intenta sincronizar catálogo remoto REST en segundo plano si hay red
    try {
      final merged = await _syncTalks();
      if (merged > 0) {
        await refreshTalks();
      }
    } catch (_) {
      // Silencioso en modo offline
    }
  }

  Future<void> refreshTalks() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final all = await _getTalks();
      final filtered = state.filter.hasActiveFilters
          ? await _getTalks(filter: state.filter)
          : all;
      state = state.copyWith(
        allTalksForFacets: all,
        talks: filtered,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No se pudo cargar el catálogo de charlas: $e',
      );
    }
  }

  Future<void> applyFilter(TalkFilter filter) async {
    state = state.copyWith(filter: filter);
    await refreshTalks();
  }

  Future<void> clearFilters() async {
    state = state.copyWith(filter: const TalkFilter());
    await refreshTalks();
  }

  Future<TalkEntity> saveTalk(TalkEntity talk) async {
    final saved = await _saveTalk(talk);
    await refreshTalks();
    return saved;
  }

  Future<BulkCsvImportSummary> importFromCsv(String rawCsv) async {
    final summary = await _importCsv(rawCsv);
    await refreshTalks();
    return summary;
  }

  Future<int> syncRemoteCatalog() async {
    state = state.copyWith(isSyncingRemote: true, clearError: true);
    try {
      final merged = await _syncTalks();
      await refreshTalks();
      state = state.copyWith(isSyncingRemote: false);
      return merged;
    } catch (e) {
      state = state.copyWith(
        isSyncingRemote: false,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }
}

final talksProvider =
    NotifierProvider<TalksNotifier, TalksState>(TalksNotifier.new);

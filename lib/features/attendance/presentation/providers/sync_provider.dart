import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_providers.dart';
import '../../domain/entities/sync_queue_item.dart';
import '../../domain/usecases/attendance_usecases.dart';
import '../../../talks/presentation/providers/talks_provider.dart';

class SyncState {
  const SyncState({
    this.isOnline = true,
    this.isSimulatedOffline = false,
    this.isSyncing = false,
    this.pendingItems = const [],
    this.lastSyncMessage,
    this.lastSyncAt,
  });

  final bool isOnline;
  final bool isSimulatedOffline;
  final bool isSyncing;
  final List<SyncQueueItem> pendingItems;
  final String? lastSyncMessage;
  final DateTime? lastSyncAt;

  int get pendingCount => pendingItems.length;

  SyncState copyWith({
    bool? isOnline,
    bool? isSimulatedOffline,
    bool? isSyncing,
    List<SyncQueueItem>? pendingItems,
    String? lastSyncMessage,
    DateTime? lastSyncAt,
  }) {
    return SyncState(
      isOnline: isOnline ?? this.isOnline,
      isSimulatedOffline: isSimulatedOffline ?? this.isSimulatedOffline,
      isSyncing: isSyncing ?? this.isSyncing,
      pendingItems: pendingItems ?? this.pendingItems,
      lastSyncMessage: lastSyncMessage ?? this.lastSyncMessage,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
    );
  }
}

class SyncNotifier extends Notifier<SyncState> {
  StreamSubscription<bool>? _connectivitySub;
  bool _wasOffline = false;

  @override
  SyncState build() {
    final networkInfo = ref.watch(networkInfoProvider);
    ref.onDispose(() {
      _connectivitySub?.cancel();
    });

    _connectivitySub = networkInfo.onConnectionStatusChanged.listen((online) {
      final recovered = _wasOffline && online;
      _wasOffline = !online;
      state = state.copyWith(
        isOnline: online,
        isSimulatedOffline: networkInfo.isSimulatedOffline,
      );
      if (recovered) {
        syncNow(isAuto: true);
      }
    });

    Future.microtask(refreshQueue);
    return SyncState(
      isOnline: !networkInfo.isSimulatedOffline,
      isSimulatedOffline: networkInfo.isSimulatedOffline,
    );
  }

  Future<void> refreshQueue() async {
    final repo = ref.read(attendanceRepositoryProvider);
    final items = await repo.getPendingQueue();
    final online = await ref.read(networkInfoProvider).isConnected;
    state = state.copyWith(
      pendingItems: items,
      isOnline: online,
      isSimulatedOffline: ref.read(networkInfoProvider).isSimulatedOffline,
    );
  }

  void toggleSimulatedOffline(bool offline) {
    final networkInfo = ref.read(networkInfoProvider);
    networkInfo.setSimulatedOffline(offline);
    state = state.copyWith(
      isSimulatedOffline: offline,
      isOnline: !offline,
      lastSyncMessage: offline
          ? 'Modo sin conexión activado (simulación Auditorio / Paraninfo).'
          : 'Conectividad restaurada. Verificando cola pendiente...',
    );
  }

  Future<SyncSummary> syncNow({bool isAuto = false}) async {
    if (state.isSyncing) {
      return const SyncSummary(
        processed: 0,
        succeeded: 0,
        failed: 0,
        pulledTalks: 0,
        message: 'Sincronización en curso...',
      );
    }

    state = state.copyWith(isSyncing: true);
    try {
      final repo = ref.read(attendanceRepositoryProvider);
      final summary = await SyncPendingOperationsUseCase(repo)();
      await refreshQueue();
      await ref.read(talksProvider.notifier).refreshTalks();

      state = state.copyWith(
        isSyncing: false,
        lastSyncAt: DateTime.now(),
        lastSyncMessage: isAuto
            ? 'Auto-sync al reconectar: ${summary.message}'
            : summary.message,
      );
      return summary;
    } catch (e) {
      await refreshQueue();
      state = state.copyWith(
        isSyncing: false,
        lastSyncMessage: 'Error durante sincronización: $e',
      );
      rethrow;
    }
  }
}

final syncProvider = NotifierProvider<SyncNotifier, SyncState>(SyncNotifier.new);

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/attendance/presentation/pages/sync_queue_page.dart';
import '../../features/attendance/presentation/providers/sync_provider.dart';
import '../config/app_theme.dart';

/// Banner persistente de estado Offline-First con control de simulación de red
/// y acceso directo a la cola de sincronización.
class OfflineSyncBanner extends ConsumerWidget {
  const OfflineSyncBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncProvider);
    final isOnline = syncState.isOnline;
    final pendingCount = syncState.pendingCount;

    final bgColor = isOnline
        ? (pendingCount > 0
            ? AppTheme.warningAmber.withValues(alpha: 0.12)
            : AppTheme.successGreen.withValues(alpha: 0.10))
        : AppTheme.dangerRed.withValues(alpha: 0.12);

    final fgColor = isOnline
        ? (pendingCount > 0 ? AppTheme.warningAmber : AppTheme.successGreen)
        : AppTheme.dangerRed;

    return Material(
      color: bgColor,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SyncQueuePage()),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              Icon(
                isOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                size: 18,
                color: fgColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isOnline
                          ? (pendingCount > 0
                              ? 'En línea • $pendingCount pendiente(s) por subir'
                              : 'Conectado • Sincronización al día')
                          : 'Modo Offline • Guardando en SQLite local',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: fgColor,
                      ),
                    ),
                    if (!isOnline || pendingCount > 0)
                      Text(
                        'Toca para ver la cola o alternar red',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade700,
                        ),
                      ),
                  ],
                ),
              ),
              if (pendingCount > 0 && isOnline)
                TextButton.icon(
                  onPressed: syncState.isSyncing
                      ? null
                      : () async {
                          final summary =
                              await ref.read(syncProvider.notifier).syncNow();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(summary.message)),
                            );
                          }
                        },
                  icon: syncState.isSyncing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_rounded, size: 16),
                  label: const Text('Sync'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: AppTheme.primaryCrimson,
                  ),
                ),
              const SizedBox(width: 4),
              Tooltip(
                message: 'Simular pérdida/retorno de señal en auditorio',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Offline',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade800,
                      ),
                    ),
                    Switch.adaptive(
                      value: syncState.isSimulatedOffline,
                      activeTrackColor: AppTheme.dangerRed,
                      onChanged: (val) {
                        ref
                            .read(syncProvider.notifier)
                            .toggleSimulatedOffline(val);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

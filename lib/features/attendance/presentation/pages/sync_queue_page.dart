import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../providers/sync_provider.dart';

class SyncQueuePage extends ConsumerWidget {
  const SyncQueuePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncProvider);

    final body = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      syncState.isOnline
                          ? Icons.wifi_rounded
                          : Icons.wifi_off_rounded,
                      color: syncState.isOnline
                          ? AppTheme.successGreen
                          : AppTheme.dangerRed,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            syncState.isOnline
                                ? 'Conectividad Activa'
                                : 'Sin Conexión (Modo Offline-First)',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            syncState.isSimulatedOffline
                                ? 'Simulación offline activada manualmente para pruebas.'
                                : 'Monitoreo automático de red en tiempo real.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Simular pérdida de señal (Paraninfo / Auditorio)',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Al desactivarlo, la cola pendiente se sincroniza automáticamente.',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: syncState.isSimulatedOffline,
                  onChanged: (val) {
                    ref.read(syncProvider.notifier).toggleSimulatedOffline(val);
                  },
                ),
                if (syncState.lastSyncMessage != null) ...[
                  const Divider(),
                  Text(
                    syncState.lastSyncMessage!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.grey.shade800,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                ElevatedButton.icon(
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
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.sync_rounded),
                  label: const Text('Sincronizar Cola Ahora'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Cola Pendiente en SQLite (${syncState.pendingCount})',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        if (syncState.pendingItems.isEmpty)
          const EmptyStateView(
            icon: Icons.cloud_done_outlined,
            title: 'Cola de sincronización vacía',
            subtitle:
                'Todas las charlas, asistencias y validaciones están sincronizadas con el servicio REST.',
          )
        else
          ...syncState.pendingItems.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        AppTheme.warningAmber.withValues(alpha: 0.14),
                    child: const Icon(
                      Icons.schedule_send_outlined,
                      color: AppTheme.warningAmber,
                    ),
                  ),
                  title: Text(
                    item.humanTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  subtitle: Text(
                    'Estado: ${item.status} • Intentos: ${item.attempts}\n'
                    'Creado: ${DateFormatter.toDateTime(item.createdAt)}'
                    '${item.lastError != null ? '\nError: ${item.lastError}' : ''}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    if (ModalRoute.of(context)?.canPop ?? false) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sincronización Offline-First')),
        body: body,
      );
    }
    return body;
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/di/app_providers.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../providers/sync_provider.dart';

class SyncQueuePage extends ConsumerStatefulWidget {
  const SyncQueuePage({super.key});

  @override
  ConsumerState<SyncQueuePage> createState() => _SyncQueuePageState();
}

class _SyncQueuePageState extends ConsumerState<SyncQueuePage> {
  late final TextEditingController _urlController;
  bool _checkingServer = false;
  bool? _serverReachable;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: ref.read(apiClientProvider).baseUrl,
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _saveAndTestServer() async {
    setState(() {
      _checkingServer = true;
      _serverReachable = null;
    });
    final client = ref.read(apiClientProvider);
    await client.setBaseUrl(_urlController.text);
    final ok = await client.checkRemoteServerHealth();
    if (!mounted) return;
    setState(() {
      _checkingServer = false;
      _serverReachable = ok;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Conectado al servidor REST UNSAAC (${client.baseUrl}).'
              : 'No respondió ${client.baseUrl}. Se usará fallback local hasta conectar.',
        ),
        backgroundColor: ok ? AppTheme.successGreen : AppTheme.warningAmber,
      ),
    );
    if (ok) {
      await ref.read(syncProvider.notifier).syncNow();
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    style:
                        TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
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
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.dns_outlined,
                      color: AppTheme.primaryCrimson,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Servidor REST en Vivo (Hotspot / LAN)',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (_serverReachable != null)
                      Icon(
                        _serverReachable!
                            ? Icons.check_circle_rounded
                            : Icons.warning_amber_rounded,
                        color: _serverReachable!
                            ? AppTheme.successGreen
                            : AppTheme.warningAmber,
                        size: 20,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Ingresa la URL mostrada por `dart run server/unsaac_rest_server.dart` en la laptop conectada al Hotspot.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _urlController,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'URL Servidor REST',
                    hintText: 'http://192.168.43.100:8080/v1',
                    prefixIcon: Icon(Icons.link_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _checkingServer ? null : _saveAndTestServer,
                  icon: _checkingServer
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.network_check_rounded, size: 18),
                  label: const Text('Guardar y Probar Conexión'),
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

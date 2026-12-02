import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/offline_sync_banner.dart';
import '../../../attendance/presentation/pages/admin_attendance_report_page.dart';
import '../../../attendance/presentation/pages/sync_queue_page.dart';
import '../../../attendance/presentation/providers/sync_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../talks/presentation/pages/admin_qr_broadcast_page.dart';
import '../../../talks/presentation/pages/talk_catalog_page.dart';

class AdminShellPage extends ConsumerStatefulWidget {
  const AdminShellPage({super.key});

  @override
  ConsumerState<AdminShellPage> createState() => _AdminShellPageState();
}

class _AdminShellPageState extends ConsumerState<AdminShellPage> {
  int _index = 0;

  static const _titles = [
    'Gestión de Charlas (Docente)',
    'Emisión QR Dinámico y BLE',
    'Reporte y Validación',
    'Sincronización Offline',
  ];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final pendingCount = ref.watch(syncProvider).pendingCount;

    final pages = const [
      TalkCatalogPage(),
      AdminQrBroadcastPage(),
      AdminAttendanceReportPage(),
      SyncQueuePage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_titles[_index]),
            if (user != null)
              Text(
                '${user.fullName} • ${user.universityCode}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.white.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w400,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () => ref.read(authProvider.notifier).logout(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineSyncBanner(),
          Expanded(child: pages[_index]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note_rounded),
            label: 'Charlas',
          ),
          const NavigationDestination(
            icon: Icon(Icons.qr_code_2_outlined),
            selectedIcon: Icon(Icons.qr_code_2_rounded),
            label: 'Emitir QR',
          ),
          const NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check_rounded),
            label: 'Reportes',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              child: const Icon(Icons.sync_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              child: const Icon(Icons.sync_rounded),
            ),
            label: 'Offline',
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/offline_sync_banner.dart';
import '../../../attendance/presentation/pages/proof_upload_page.dart';
import '../../../attendance/presentation/pages/qr_scanner_page.dart';
import '../../../attendance/presentation/pages/student_history_page.dart';
import '../../../attendance/presentation/providers/attendance_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../talks/presentation/pages/talk_catalog_page.dart';

class StudentShellPage extends ConsumerStatefulWidget {
  const StudentShellPage({super.key});

  @override
  ConsumerState<StudentShellPage> createState() => _StudentShellPageState();
}

class _StudentShellPageState extends ConsumerState<StudentShellPage> {
  int _index = 0;

  static const _titles = [
    'Catálogo de Charlas CC',
    'Escanear QR Dinámico',
    'Comprobante Contingencia',
    'Mi Historial y Horas',
  ];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final historyCount = ref.watch(studentAttendanceProvider).records.length;

    final pages = const [
      TalkCatalogPage(),
      QrScannerPage(),
      ProofUploadPage(),
      StudentHistoryPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_titles[_index]),
            if (user != null)
              Text(
                '${user.fullName} • Cód. ${user.universityCode}',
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
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Catálogo',
          ),
          const NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_outlined),
            selectedIcon: Icon(Icons.qr_code_scanner_rounded),
            label: 'Escanear',
          ),
          const NavigationDestination(
            icon: Icon(Icons.upload_file_outlined),
            selectedIcon: Icon(Icons.upload_file_rounded),
            label: 'Comprobante',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: historyCount > 0,
              label: Text('$historyCount'),
              child: const Icon(Icons.history_edu_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: historyCount > 0,
              label: Text('$historyCount'),
              child: const Icon(Icons.history_edu_rounded),
            ),
            label: 'Historial',
          ),
        ],
      ),
    );
  }
}

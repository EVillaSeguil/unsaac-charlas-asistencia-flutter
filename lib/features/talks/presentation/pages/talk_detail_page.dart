import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/di/app_providers.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../attendance/presentation/pages/admin_attendance_report_page.dart';
import '../../../attendance/presentation/pages/proof_upload_page.dart';
import '../../../attendance/presentation/pages/qr_scanner_page.dart';
import '../../../attendance/presentation/providers/attendance_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/talk_entity.dart';
import '../providers/talks_provider.dart';
import 'admin_qr_broadcast_page.dart';
import 'talk_form_page.dart';

class TalkDetailPage extends ConsumerWidget {
  const TalkDetailPage({super.key, required this.talkId});

  final String talkId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final talksState = ref.watch(talksProvider);
    TalkEntity? talk;
    for (final t in talksState.allTalksForFacets) {
      if (t.id == talkId) {
        talk = t;
        break;
      }
    }

    if (talk == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detalle de Charla')),
        body: const Center(child: Text('Charla no encontrada.')),
      );
    }

    final user = ref.watch(authProvider).user;
    final isAdmin = user?.isAdmin ?? false;
    final studentAttendance = isAdmin
        ? null
        : ref.watch(studentAttendanceProvider).findForTalk(talk.id);

    final nearbyService = ref.watch(nearbyBroadcastServiceProvider);
    final isNearbyActive = nearbyService.isBroadcasting(talk.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de Charla'),
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: 'Editar charla',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TalkFormPage(initialTalk: talk),
                  ),
                );
              },
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryCrimson.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            talk.area,
                            style: const TextStyle(
                              color: AppTheme.primaryCrimson,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          talk.id,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      talk.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      talk.description,
                      style: TextStyle(
                        fontSize: 14.5,
                        color: Colors.grey.shade800,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 10),
                    _DetailRow(
                      icon: Icons.person_outline,
                      label: 'Ponente',
                      value: '${talk.speaker} (${talk.speakerDegree})',
                    ),
                    _DetailRow(
                      icon: Icons.calendar_month_outlined,
                      label: 'Fecha y horario',
                      value:
                          '${DateFormatter.toReadableDate(talk.date)} • ${talk.startTime} - ${talk.endTime}',
                    ),
                    _DetailRow(
                      icon: Icons.schedule_outlined,
                      label: 'Duración acreditada',
                      value: '${talk.durationHours} hora(s) académicas',
                    ),
                    _DetailRow(
                      icon: Icons.location_on_outlined,
                      label: 'Auditorio / Lugar',
                      value: '${talk.location} (${talk.modality})',
                    ),
                    _DetailRow(
                      icon: Icons.groups_outlined,
                      label: 'Aforo máximo',
                      value: '${talk.capacity} asistentes',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (isAdmin) ...[
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          AdminQrBroadcastPage(initialTalkId: talk!.id),
                    ),
                  );
                },
                icon: const Icon(Icons.qr_code_2_rounded),
                label: const Text('Proyectar QR Dinámico y Señal BLE'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          AdminAttendanceReportPage(initialTalkId: talk!.id),
                    ),
                  );
                },
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text('Ver Asistentes y Validar Comprobantes'),
              ),
            ] else ...[
              if (studentAttendance != null)
                Card(
                  color: AppTheme.successGreen.withValues(alpha: 0.06),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tu asistencia ya está registrada',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            StatusBadge.validation(
                              studentAttendance.validationStatus,
                            ),
                            StatusBadge.sync(studentAttendance.syncStatus),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Método: ${studentAttendance.method.label}\n'
                          'Fecha: ${DateFormatter.toDateTime(studentAttendance.registeredAt)}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        if (studentAttendance.reviewerNote != null &&
                            studentAttendance.reviewerNote!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Observación docente: ${studentAttendance.reviewerNote}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              else ...[
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const QrScannerPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: const Text('Marcar Asistencia con QR Dinámico'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ProofUploadPage(initialTalkId: talk!.id),
                      ),
                    );
                  },
                  icon: const Icon(Icons.upload_file_outlined),
                  label: const Text('Subir Comprobante Foto/PDF (Contingencia)'),
                ),
                if (isNearbyActive) ...[
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final beacon = nearbyService.activeBeacons
                          .firstWhere((b) => b.talkId == talk!.id);
                      try {
                        await ref
                            .read(studentAttendanceProvider.notifier)
                            .registerNearby(
                              talkId: talk!.id,
                              beaconToken: beacon.beaconToken,
                            );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Asistencia registrada por proximidad Bluetooth.',
                              ),
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(e.toString())),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.bluetooth_connected_rounded),
                    label: const Text('Registrar por Proximidad Bluetooth'),
                  ),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryCrimson),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

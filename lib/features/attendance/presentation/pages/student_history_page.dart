import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_theme.dart';
import '../../../../core/di/app_providers.dart';
import '../../../../core/services/nearby_broadcast_service.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/attendance_provider.dart';
import '../widgets/proof_viewer_dialog.dart';

class StudentHistoryPage extends ConsumerWidget {
  const StudentHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final state = ref.watch(studentAttendanceProvider);
    final nearbyService = ref.watch(nearbyBroadcastServiceProvider);

    final progress =
        (state.approvedHours / AppConfig.targetCycleHours).clamp(0.0, 1.0);

    return RefreshIndicator(
      onRefresh: () async {
        if (user != null) {
          await ref
              .read(studentAttendanceProvider.notifier)
              .loadStudentHistory(user.id);
        }
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 80),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryCrimson, AppTheme.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.fullName ?? 'Estudiante UNSAAC',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Código: ${user?.universityCode ?? '-'} • ${user?.semester ?? ''}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _KpiBox(
                      value: '${state.approvedHours.toStringAsFixed(1)} h',
                      label: 'Horas Aprobadas',
                    ),
                    const SizedBox(width: 10),
                    _KpiBox(
                      value: '${state.approvedCount}',
                      label: 'Charlas Validadas',
                    ),
                    const SizedBox(width: 10),
                    _KpiBox(
                      value: '${state.pendingValidationCount}',
                      label: 'En Revisión',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Meta del ciclo (${AppConfig.targetCycleHours.toInt()} h)',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${(progress * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(6),
                  backgroundColor: Colors.white.withValues(alpha: 0.25),
                  color: AppTheme.secondaryGold,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          StreamBuilder<List<NearbyTalkBeacon>>(
            initialData: nearbyService.activeBeacons,
            stream: nearbyService.beaconsStream,
            builder: (context, snapshot) {
              final beacons = snapshot.data ?? [];
              if (beacons.isEmpty) return const SizedBox.shrink();
              return Card(
                color: AppTheme.infoBlue.withValues(alpha: 0.08),
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.bluetooth_searching_rounded,
                            color: AppTheme.infoBlue,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Charla cercana detectada por Bluetooth',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.infoBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...beacons.map(
                        (b) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            b.talkTitle,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: Text(
                            '${b.speaker} • ${b.location} (${b.rssi} dBm)',
                          ),
                          trailing: FilledButton(
                            onPressed: () async {
                              try {
                                await ref
                                    .read(studentAttendanceProvider.notifier)
                                    .registerNearby(
                                      talkId: b.talkId,
                                      beaconToken: b.beaconToken,
                                    );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Asistencia marcada por proximidad.',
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
                            child: const Text('Marcar'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          Text(
            'Historial de Asistencias (${state.records.length})',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          if (state.isLoading && state.records.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (state.records.isEmpty)
            const EmptyStateView(
              icon: Icons.history_edu_outlined,
              title: 'Sin asistencias registradas',
              subtitle:
                  'Escanea el QR dinámico en una charla o sube tu comprobante en caso de contingencia.',
            )
          else
            ...state.records.map(
              (att) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      showDialog<void>(
                        context: context,
                        builder: (_) => ProofViewerDialog(
                          attendance: att,
                          canReview: false,
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  att.talkTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${att.talkHours} h',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.primaryCrimson,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${att.method.label} • ${DateFormatter.toDateTime(att.registeredAt)}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              StatusBadge.validation(att.validationStatus),
                              StatusBadge.sync(att.syncStatus),
                            ],
                          ),
                          if (att.reviewerNote != null &&
                              att.reviewerNote!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Revisión: ${att.reviewerNote}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.grey.shade800,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KpiBox extends StatelessWidget {
  const _KpiBox({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

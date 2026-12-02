import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../talks/domain/entities/talk_entity.dart';
import '../../../talks/presentation/providers/talks_provider.dart';
import '../../domain/entities/attendance_entity.dart';
import '../providers/attendance_provider.dart';
import '../widgets/proof_viewer_dialog.dart';

class AdminAttendanceReportPage extends ConsumerStatefulWidget {
  const AdminAttendanceReportPage({super.key, this.initialTalkId});

  final String? initialTalkId;

  @override
  ConsumerState<AdminAttendanceReportPage> createState() =>
      _AdminAttendanceReportPageState();
}

class _AdminAttendanceReportPageState
    extends ConsumerState<AdminAttendanceReportPage> {
  String? _selectedTalkId;
  ValidationStatus? _statusFilter;

  @override
  void initState() {
    super.initState();
    _selectedTalkId = widget.initialTalkId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(adminAttendanceProvider.notifier).loadAll(talkId: _selectedTalkId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final talks = ref.watch(talksProvider).allTalksForFacets;
    final reportState = ref.watch(adminAttendanceProvider);

    final filteredRecords = _statusFilter == null
        ? reportState.records
        : reportState.records
            .where((r) => r.validationStatus == _statusFilter)
            .toList();

    final pendingProofCount = reportState.records
        .where((r) => r.validationStatus == ValidationStatus.pending)
        .length;
    final approvedCount = reportState.records
        .where((r) => r.validationStatus == ValidationStatus.approved)
        .length;

    final body = RefreshIndicator(
      onRefresh: () => ref
          .read(adminAttendanceProvider.notifier)
          .loadAll(talkId: _selectedTalkId),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 80),
        children: [
          Row(
            children: [
              _StatChip(
                label: 'Total',
                value: '${reportState.records.length}',
                color: AppTheme.primaryCrimson,
              ),
              const SizedBox(width: 8),
              _StatChip(
                label: 'Aprobadas',
                value: '$approvedCount',
                color: AppTheme.successGreen,
              ),
              const SizedBox(width: 8),
              _StatChip(
                label: 'Por Validar',
                value: '$pendingProofCount',
                color: AppTheme.warningAmber,
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _selectedTalkId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Filtrar por charla',
              prefixIcon: Icon(Icons.filter_list_rounded),
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Todas las charlas'),
              ),
              ...talks.map(
                (TalkEntity t) => DropdownMenuItem<String?>(
                  value: t.id,
                  child: Text(
                    '${t.id} • ${t.title}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (val) {
              setState(() => _selectedTalkId = val);
              ref.read(adminAttendanceProvider.notifier).loadAll(talkId: val);
            },
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Todos'),
                    selected: _statusFilter == null,
                    onSelected: (_) => setState(() => _statusFilter = null),
                  ),
                ),
                ...ValidationStatus.values.map(
                  (status) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(status.label),
                      selected: _statusFilter == status,
                      onSelected: (_) =>
                          setState(() => _statusFilter = status),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (reportState.isLoading && reportState.records.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filteredRecords.isEmpty)
            const EmptyStateView(
              icon: Icons.people_outline_rounded,
              title: 'No hay asistentes registrados',
              subtitle:
                  'Los registros aparecerán aquí cuando los estudiantes escaneen el QR o envíen comprobantes.',
            )
          else
            ...filteredRecords.map(
              (att) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor:
                                  AppTheme.primaryCrimson.withValues(alpha: 0.12),
                              child: Text(
                                att.studentName.isNotEmpty
                                    ? att.studentName[0].toUpperCase()
                                    : 'E',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.primaryCrimson,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    att.studentName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  Text(
                                    'Código ${att.studentCode} • ${att.talkId}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                showDialog<void>(
                                  context: context,
                                  builder: (_) => ProofViewerDialog(
                                    attendance: att,
                                    canReview: true,
                                    onDecision: (decision, note) async {
                                      await ref
                                          .read(
                                            adminAttendanceProvider.notifier,
                                          )
                                          .validateProof(
                                            attendanceId: att.id,
                                            decision: decision,
                                            reviewerNote: note,
                                            activeTalkFilter: _selectedTalkId,
                                          );
                                    },
                                  ),
                                );
                              },
                              child: Text(
                                att.validationStatus == ValidationStatus.pending
                                    ? 'Validar'
                                    : 'Revisar',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${att.talkTitle} (${att.talkHours} h)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${att.method.label} • ${DateFormatter.toDateTime(att.registeredAt)}',
                          style: TextStyle(
                            fontSize: 12,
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
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (widget.initialTalkId != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Reporte de Asistentes')),
        body: body,
      );
    }
    return body;
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }
}

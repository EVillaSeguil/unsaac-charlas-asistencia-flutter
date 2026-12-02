import 'package:flutter/material.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../attendance/domain/entities/attendance_entity.dart';
import '../../domain/entities/talk_entity.dart';

class TalkCard extends StatelessWidget {
  const TalkCard({
    super.key,
    required this.talk,
    required this.onTap,
    this.studentAttendance,
    this.isAdmin = false,
    this.onEmitQr,
    this.onEdit,
  });

  final TalkEntity talk;
  final VoidCallback onTap;
  final AttendanceEntity? studentAttendance;
  final bool isAdmin;
  final VoidCallback? onEmitQr;
  final VoidCallback? onEdit;

  Color _areaColor(String area) {
    final lower = area.toLowerCase();
    if (lower.contains('inteligencia')) return const Color(0xFF6D28D9);
    if (lower.contains('software')) return AppTheme.primaryCrimson;
    if (lower.contains('ciberseguridad')) return const Color(0xFFB45309);
    if (lower.contains('gráfica')) return const Color(0xFF0F766E);
    if (lower.contains('redes') || lower.contains('distribuidos')) {
      return AppTheme.infoBlue;
    }
    return const Color(0xFF334155);
  }

  @override
  Widget build(BuildContext context) {
    final areaColor = _areaColor(talk.area);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: areaColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      talk.area,
                      style: TextStyle(
                        color: areaColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (!talk.isSynced)
                    const Padding(
                      padding: EdgeInsets.only(right: 6),
                      child: Icon(
                        Icons.cloud_upload_outlined,
                        size: 16,
                        color: AppTheme.warningAmber,
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${talk.durationHours.toStringAsFixed(talk.durationHours.truncateToDouble() == talk.durationHours ? 0 : 1)} h',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                talk.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 16,
                    color: Colors.black54,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${talk.speaker} • ${talk.speakerDegree}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  _MetaChip(
                    icon: Icons.calendar_today_outlined,
                    text:
                        '${DateFormatter.toReadableDate(talk.date)} • ${talk.startTime}-${talk.endTime}',
                  ),
                  _MetaChip(
                    icon: Icons.location_on_outlined,
                    text: talk.location,
                  ),
                ],
              ),
              if (studentAttendance != null) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    StatusBadge.validation(studentAttendance!.validationStatus),
                    StatusBadge.sync(studentAttendance!.syncStatus),
                  ],
                ),
              ],
              if (isAdmin && (onEmitQr != null || onEdit != null)) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (onEdit != null)
                      TextButton.icon(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text('Editar'),
                      ),
                    const Spacer(),
                    if (onEmitQr != null)
                      FilledButton.icon(
                        onPressed: onEmitQr,
                        icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                        label: const Text('Emitir QR / BLE'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primaryCrimson,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.primaryCrimson),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
          ),
        ),
      ],
    );
  }
}

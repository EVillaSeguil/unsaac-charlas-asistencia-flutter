import 'package:flutter/material.dart';

import '../../features/attendance/domain/entities/attendance_entity.dart';
import '../config/app_theme.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  factory StatusBadge.validation(ValidationStatus status) {
    switch (status) {
      case ValidationStatus.approved:
        return const StatusBadge(
          label: 'Aprobada',
          color: AppTheme.successGreen,
          icon: Icons.verified_rounded,
        );
      case ValidationStatus.pending:
        return const StatusBadge(
          label: 'En revisión',
          color: AppTheme.warningAmber,
          icon: Icons.hourglass_top_rounded,
        );
      case ValidationStatus.rejected:
        return const StatusBadge(
          label: 'Rechazada',
          color: AppTheme.dangerRed,
          icon: Icons.cancel_rounded,
        );
    }
  }

  factory StatusBadge.sync(SyncStatus status) {
    if (!status.isPending) {
      return const StatusBadge(
        label: 'Sincronizado',
        color: AppTheme.infoBlue,
        icon: Icons.cloud_done_outlined,
      );
    }
    return StatusBadge(
      label: status == SyncStatus.syncError ? 'Error Sync' : 'Pendiente Sync',
      color: status == SyncStatus.syncError
          ? AppTheme.dangerRed
          : AppTheme.warningAmber,
      icon: Icons.cloud_upload_outlined,
    );
  }

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

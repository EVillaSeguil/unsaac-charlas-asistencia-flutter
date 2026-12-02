import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../domain/entities/attendance_entity.dart';

class ProofViewerDialog extends StatefulWidget {
  const ProofViewerDialog({
    super.key,
    required this.attendance,
    required this.canReview,
    this.onDecision,
  });

  final AttendanceEntity attendance;
  final bool canReview;
  final Future<void> Function(ValidationStatus decision, String note)? onDecision;

  @override
  State<ProofViewerDialog> createState() => _ProofViewerDialogState();
}

class _ProofViewerDialogState extends State<ProofViewerDialog> {
  late final TextEditingController _noteController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(
      text: widget.attendance.reviewerNote ?? '',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submitDecision(ValidationStatus status) async {
    if (widget.onDecision == null) return;
    setState(() => _saving = true);
    try {
      await widget.onDecision!(status, _noteController.text);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final att = widget.attendance;
    final hasLocalFile =
        att.proofPath != null && File(att.proofPath!).existsSync();

    return AlertDialog(
      title: Text(
        att.studentName,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Código: ${att.studentCode} • ${att.talkTitle}',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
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
              const SizedBox(height: 12),
              Text(
                'Método: ${att.method.label}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              Text(
                'Registrado: ${DateFormatter.toDateTime(att.registeredAt)}',
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
              ),
              if (att.studentNote != null && att.studentNote!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.scaffoldBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Nota del estudiante: ${att.studentNote}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
              if (att.proofName != null) ...[
                const SizedBox(height: 12),
                const Text(
                  'Comprobante Adjunto:',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 6),
                if (att.proofType == 'image' && hasLocalFile)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(att.proofPath!),
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.dangerRed.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppTheme.dangerRed.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          att.proofType == 'pdf'
                              ? Icons.picture_as_pdf_rounded
                              : Icons.attach_file_rounded,
                          color: AppTheme.dangerRed,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                att.proofName!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                hasLocalFile
                                    ? 'Documento PDF almacenado offline (${(File(att.proofPath!).lengthSync() / 1024).toStringAsFixed(1)} KB)'
                                    : 'Archivo referenciado: ${att.proofPath ?? att.proofName}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              if (widget.canReview) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _noteController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Observación de validación (opcional)',
                    hintText: 'Ej. Comprobante verificado en lista de aula.',
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: widget.canReview
          ? [
              TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: const Text('Cerrar'),
              ),
              OutlinedButton.icon(
                onPressed: _saving
                    ? null
                    : () => _submitDecision(ValidationStatus.rejected),
                icon: const Icon(Icons.close_rounded, color: AppTheme.dangerRed),
                label: const Text(
                  'Rechazar',
                  style: TextStyle(color: AppTheme.dangerRed),
                ),
              ),
              FilledButton.icon(
                onPressed: _saving
                    ? null
                    : () => _submitDecision(ValidationStatus.approved),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.successGreen,
                ),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Aprobar'),
              ),
            ]
          : [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cerrar'),
              ),
            ],
    );
  }
}

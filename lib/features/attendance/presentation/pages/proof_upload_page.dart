import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../../../../core/config/app_theme.dart';
import '../../../talks/domain/entities/talk_entity.dart';
import '../../../talks/presentation/providers/talks_provider.dart';
import '../providers/attendance_provider.dart';

class ProofUploadPage extends ConsumerStatefulWidget {
  const ProofUploadPage({super.key, this.initialTalkId});

  final String? initialTalkId;

  @override
  ConsumerState<ProofUploadPage> createState() => _ProofUploadPageState();
}

class _ProofUploadPageState extends ConsumerState<ProofUploadPage> {
  final _noteController = TextEditingController();
  final _imagePicker = ImagePicker();

  String? _selectedTalkId;
  String? _filePath;
  String? _fileName;
  String? _proofType;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedTalkId = widget.initialTalkId;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked == null) return;
      setState(() {
        _filePath = picked.path;
        _fileName = p.basename(picked.path);
        _proofType = 'image';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo obtener la imagen: $e')),
      );
    }
  }

  Future<void> _pickPdfOrImageFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      if (file.path == null) {
        throw Exception('Ruta de archivo no disponible.');
      }
      final ext = p.extension(file.name).toLowerCase();
      setState(() {
        _filePath = file.path;
        _fileName = file.name;
        _proofType = ext == '.pdf' ? 'pdf' : 'image';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo seleccionar el archivo: $e')),
      );
    }
  }

  Future<void> _submit() async {
    if (_selectedTalkId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una charla primero.')),
      );
      return;
    }
    if (_filePath == null || _fileName == null || _proofType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Adjunta una foto o documento PDF como comprobante.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final att = await ref
          .read(studentAttendanceProvider.notifier)
          .registerProof(
            talkId: _selectedTalkId!,
            sourceFilePath: _filePath!,
            fileName: _fileName!,
            proofType: _proofType!,
            studentNote: _noteController.text,
          );
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            att.syncStatus.isPending
                ? 'Comprobante guardado en SQLite. Queda pendiente de sync y revisión docente.'
                : 'Comprobante enviado. Queda en revisión del docente.',
          ),
        ),
      );
      setState(() {
        _filePath = null;
        _fileName = null;
        _proofType = null;
        _noteController.clear();
      });
      if (ModalRoute.of(context)?.canPop ?? false) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.dangerRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final talks = ref.watch(talksProvider).allTalksForFacets;
    if (_selectedTalkId == null && talks.isNotEmpty) {
      _selectedTalkId = talks.first.id;
    }

    final body = SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.assignment_late_outlined,
                    color: AppTheme.warningAmber,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Registro por Contingencia (Foto / PDF)',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Si no pudiste escanear el QR en el auditorio, adjunta una fotografía de tu asistencia o un resumen en PDF para que el docente lo valide.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 16),
              if (talks.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: talks.any((t) => t.id == _selectedTalkId)
                      ? _selectedTalkId
                      : talks.first.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Charla asistida',
                    prefixIcon: Icon(Icons.event_note_outlined),
                  ),
                  items: talks
                      .map(
                        (TalkEntity t) => DropdownMenuItem<String>(
                          value: t.id,
                          child: Text(
                            '${t.id} • ${t.title}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedTalkId = v),
                ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const Text('Tomar Foto'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Galería'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pickPdfOrImageFile,
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Archivo PDF / Img'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_filePath != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.scaffoldBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _proofType == 'pdf'
                                ? Icons.picture_as_pdf_rounded
                                : Icons.image_rounded,
                            color: _proofType == 'pdf'
                                ? AppTheme.dangerRed
                                : AppTheme.infoBlue,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _fileName ?? 'Archivo adjunto',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              setState(() {
                                _filePath = null;
                                _fileName = null;
                                _proofType = null;
                              });
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                        ],
                      ),
                      if (_proofType == 'image' &&
                          File(_filePath!).existsSync()) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            File(_filePath!),
                            height: 170,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              TextField(
                controller: _noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Resumen o comentario de contingencia',
                  hintText:
                      'Ej. Asistí en el Paraninfo, adjunto resumen de la ponencia y captura de ingreso.',
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submit,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.cloud_upload_outlined),
                label: const Text('Enviar Comprobante'),
              ),
            ],
          ),
        ),
      ),
    );

    if (ModalRoute.of(context)?.canPop ?? false) {
      return Scaffold(
        appBar: AppBar(title: const Text('Subir Comprobante')),
        body: body,
      );
    }
    return body;
  }
}

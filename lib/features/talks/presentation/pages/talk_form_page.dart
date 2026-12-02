import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../attendance/presentation/providers/sync_provider.dart';
import '../../domain/entities/talk_entity.dart';
import '../providers/talks_provider.dart';

class TalkFormPage extends ConsumerStatefulWidget {
  const TalkFormPage({super.key, this.initialTalk});

  final TalkEntity? initialTalk;

  @override
  ConsumerState<TalkFormPage> createState() => _TalkFormPageState();
}

class _TalkFormPageState extends ConsumerState<TalkFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late final TextEditingController _speakerController;
  late final TextEditingController _degreeController;
  late final TextEditingController _startController;
  late final TextEditingController _endController;
  late final TextEditingController _hoursController;
  late final TextEditingController _locationController;
  late final TextEditingController _capacityController;

  late String _selectedArea;
  late String _selectedModality;
  late DateTime _selectedDate;
  bool _isSaving = false;

  static const _areas = [
    'Inteligencia Artificial',
    'Ingeniería de Software',
    'Ciberseguridad',
    'Computación Gráfica',
    'Redes y Sistemas Distribuidos',
    'Ciencia de Datos',
    'Teoría de la Computación',
  ];

  static const _modalities = ['Presencial', 'Híbrida', 'Virtual'];

  @override
  void initState() {
    super.initState();
    final t = widget.initialTalk;
    _titleController = TextEditingController(text: t?.title ?? '');
    _descController = TextEditingController(text: t?.description ?? '');
    _speakerController = TextEditingController(text: t?.speaker ?? '');
    _degreeController = TextEditingController(
      text: t?.speakerDegree ?? 'Dr. / MSc. en Ciencias de la Computación',
    );
    _startController = TextEditingController(text: t?.startTime ?? '10:00');
    _endController = TextEditingController(text: t?.endTime ?? '12:00');
    _hoursController = TextEditingController(
      text: t != null ? t.durationHours.toString() : '2',
    );
    _locationController = TextEditingController(
      text: t?.location ?? 'Paraninfo Universitario UNSAAC',
    );
    _capacityController = TextEditingController(
      text: t != null ? t.capacity.toString() : '120',
    );
    _selectedArea = t != null && _areas.contains(t.area)
        ? t.area
        : _areas.first;
    _selectedModality = t != null && _modalities.contains(t.modality)
        ? t.modality
        : _modalities.first;
    _selectedDate = t?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _speakerController.dispose();
    _degreeController.dispose();
    _startController.dispose();
    _endController.dispose();
    _hoursController.dispose();
    _locationController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final isEdit = widget.initialTalk != null;
      final id = isEdit
          ? widget.initialTalk!.id
          : 'CC-${DateTime.now().year}-${const Uuid().v4().substring(0, 4).toUpperCase()}';

      final talk = TalkEntity(
        id: id,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        speaker: _speakerController.text.trim(),
        speakerDegree: _degreeController.text.trim(),
        area: _selectedArea,
        date: _selectedDate,
        startTime: _startController.text.trim(),
        endTime: _endController.text.trim(),
        durationHours: double.parse(
          _hoursController.text.trim().replaceAll(',', '.'),
        ),
        location: _locationController.text.trim(),
        capacity: int.tryParse(_capacityController.text.trim()) ?? 100,
        modality: _selectedModality,
        isSynced: false,
        updatedAt: DateTime.now(),
        source: isEdit ? widget.initialTalk!.source : 'manual',
      );

      final saved = await ref.read(talksProvider.notifier).saveTalk(talk);
      await ref.read(syncProvider.notifier).refreshQueue();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved.isSynced
                ? 'Charla guardada y sincronizada con REST.'
                : 'Charla guardada en SQLite (se sincronizará al reconectar).',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialTalk != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Editar Charla' : 'Nueva Charla CC - UNSAAC'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Título de la charla',
                      ),
                      validator: (v) =>
                          Validators.requiredField(v, label: 'El título'),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedArea,
                      decoration: const InputDecoration(
                        labelText: 'Área de Ciencias de la Computación',
                      ),
                      items: _areas
                          .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedArea = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _descController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Descripción / Sumilla',
                      ),
                      validator: (v) =>
                          Validators.requiredField(v, label: 'La descripción'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _speakerController,
                      decoration: const InputDecoration(
                        labelText: 'Ponente',
                      ),
                      validator: (v) =>
                          Validators.requiredField(v, label: 'El ponente'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _degreeController,
                      decoration: const InputDecoration(
                        labelText: 'Grado o especialidad del ponente',
                      ),
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2025),
                          lastDate: DateTime(2028),
                        );
                        if (picked != null) {
                          setState(() => _selectedDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Fecha programada',
                          prefixIcon: Icon(Icons.calendar_today_outlined),
                        ),
                        child: Text(DateFormatter.toReadableDate(_selectedDate)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _startController,
                            decoration: const InputDecoration(
                              labelText: 'Hora inicio',
                            ),
                            validator: (v) =>
                                Validators.requiredField(v, label: 'Hora inicio'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _endController,
                            decoration: const InputDecoration(
                              labelText: 'Hora fin',
                            ),
                            validator: (v) =>
                                Validators.requiredField(v, label: 'Hora fin'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _hoursController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Horas académicas',
                            ),
                            validator: (v) => Validators.positiveNumber(
                              v,
                              label: 'Las horas',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _capacityController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Aforo',
                            ),
                            validator: (v) => Validators.positiveNumber(
                              v,
                              label: 'El aforo',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: 'Auditorio / Ubicación',
                      ),
                      validator: (v) =>
                          Validators.requiredField(v, label: 'La ubicación'),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedModality,
                      decoration: const InputDecoration(labelText: 'Modalidad'),
                      items: _modalities
                          .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedModality = v);
                      },
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(isEdit ? 'Guardar cambios' : 'Publicar charla'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

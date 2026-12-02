import 'package:csv/csv.dart';
import 'package:uuid/uuid.dart';

import '../../features/talks/domain/entities/talk_entity.dart';
import '../errors/exceptions.dart';
import 'date_formatter.dart';

/// Resultado detallado del parsing de un archivo CSV de charlas.
class CsvParseResult {
  const CsvParseResult({
    required this.talks,
    required this.errors,
    required this.totalRowsProcessed,
  });

  final List<TalkEntity> talks;
  final List<String> errors;
  final int totalRowsProcessed;
}

/// Parser de CSV para precarga desde assets y carga masiva del docente.
class TalkCsvParser {
  TalkCsvParser._();

  static const _uuid = Uuid();

  static CsvParseResult parse(String rawCsv) {
    final normalized = rawCsv.replaceFirst('\uFEFF', '').trim();
    if (normalized.isEmpty) {
      throw const CsvException('El archivo CSV está vacío.');
    }

    final rows = Csv(
      autoDetect: true,
      skipEmptyLines: true,
    ).decode(normalized);

    if (rows.length < 2) {
      throw const CsvException(
        'El CSV debe incluir fila de encabezados y al menos una charla.',
      );
    }

    final headers = rows.first
        .map((cell) => cell.toString().trim().toLowerCase())
        .toList();

    final colIndex = <String, int>{};
    for (var i = 0; i < headers.length; i++) {
      colIndex[headers[i]] = i;
    }

    const requiredColumns = ['titulo', 'ponente', 'area', 'fecha'];
    for (final req in requiredColumns) {
      if (!colIndex.containsKey(req)) {
        throw CsvException(
          'Falta la columna obligatoria "$req" en el archivo CSV.',
        );
      }
    }

    final talks = <TalkEntity>[];
    final errors = <String>[];
    final now = DateTime.now();

    for (var rowIdx = 1; rowIdx < rows.length; rowIdx++) {
      final row = rows[rowIdx];
      String cell(String key, {String fallback = ''}) {
        final idx = colIndex[key];
        if (idx == null || idx >= row.length) return fallback;
        return row[idx].toString().trim();
      }

      try {
        final idRaw = cell('id');
        final title = cell('titulo');
        final speaker = cell('ponente');
        final area = cell('area');
        final dateRaw = cell('fecha');

        if (title.isEmpty || speaker.isEmpty || area.isEmpty || dateRaw.isEmpty) {
          errors.add('Fila ${rowIdx + 1}: faltan campos obligatorios.');
          continue;
        }

        final date = DateFormatter.tryParseIsoDate(dateRaw);
        if (date == null) {
          errors.add('Fila ${rowIdx + 1}: fecha inválida "$dateRaw" (use YYYY-MM-DD).');
          continue;
        }

        final durationRaw = cell('duracion_horas', fallback: '2');
        final durationHours =
            double.tryParse(durationRaw.replaceAll(',', '.')) ?? 2.0;
        final capacityRaw = cell('capacidad', fallback: '100');
        final capacity = int.tryParse(capacityRaw) ?? 100;

        final talk = TalkEntity(
          id: idRaw.isNotEmpty ? idRaw : 'CSV-${_uuid.v4().substring(0, 8)}',
          title: title,
          description: cell(
            'descripcion',
            fallback: 'Charla magistral de Ciencias de la Computación - UNSAAC.',
          ),
          speaker: speaker,
          speakerDegree: cell('grado_ponente', fallback: 'Ponente Invitado'),
          area: area,
          date: date,
          startTime: cell('hora_inicio', fallback: '10:00'),
          endTime: cell('hora_fin', fallback: '12:00'),
          durationHours: durationHours > 0 ? durationHours : 2.0,
          location: cell('ubicacion', fallback: 'Paraninfo Universitario UNSAAC'),
          capacity: capacity > 0 ? capacity : 100,
          modality: cell('modalidad', fallback: 'Presencial'),
          isSynced: true,
          updatedAt: now,
          source: 'csv',
        );
        talks.add(talk);
      } catch (e) {
        errors.add('Fila ${rowIdx + 1}: error al procesar ($e).');
      }
    }

    return CsvParseResult(
      talks: talks,
      errors: errors,
      totalRowsProcessed: rows.length - 1,
    );
  }
}

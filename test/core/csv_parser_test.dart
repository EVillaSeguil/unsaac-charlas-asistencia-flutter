import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:unsaac_charlas_asistencia/core/errors/exceptions.dart';
import 'package:unsaac_charlas_asistencia/core/utils/csv_parser.dart';

void main() {
  group('TalkCsvParser', () {
    test('parsea correctamente el archivo oficial assets/charlas_cc_unsaac.csv', () {
      final raw = File('assets/charlas_cc_unsaac.csv').readAsStringSync();
      final result = TalkCsvParser.parse(raw);

      expect(result.errors, isEmpty);
      expect(result.talks.length, 12);
      expect(result.talks.first.id, 'CC-2026-001');
      expect(result.talks.first.area, 'Ingeniería de Software');
      expect(result.talks.first.location, 'Paraninfo Universitario UNSAAC');
    });

    test('reporta filas inválidas sin abortar filas válidas', () {
      const sample = '''
id,titulo,ponente,area,fecha,duracion_horas
T-1,"IA Generativa","Dra. Huamán","Inteligencia Artificial",2026-12-05,2
T-2,"Sin fecha válida","Dr. Quispe","Ciberseguridad",fecha-mala,2
''';
      final result = TalkCsvParser.parse(sample);

      expect(result.talks.length, 1);
      expect(result.talks.first.id, 'T-1');
      expect(result.errors.length, 1);
    });

    test('lanza CsvException si faltan columnas obligatorias', () {
      const invalid = 'id,titulo\n1,Charla sin ponente ni fecha';
      expect(
        () => TalkCsvParser.parse(invalid),
        throwsA(isA<CsvException>()),
      );
    });
  });
}

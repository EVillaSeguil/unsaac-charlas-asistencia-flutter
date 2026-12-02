import 'dart:convert';

/// Servidor REST/JSON simulado embebido para garantizar funcionamiento completo
/// cuando no hay un backend externo levantado, respondiendo con payloads JSON reales.
class MockApiServer {
  final Map<String, Map<String, dynamic>> _talksStore = {};
  final Map<String, Map<String, dynamic>> _attendancesStore = {};
  final List<String> _requestLog = [];

  List<String> get requestLog => List.unmodifiable(_requestLog);

  void seedInitialTalks(List<Map<String, dynamic>> talks) {
    for (final talk in talks) {
      final id = talk['id']?.toString();
      if (id != null && !_talksStore.containsKey(id)) {
        _talksStore[id] = Map<String, dynamic>.from(talk);
      }
    }
  }

  Future<MockHttpResponse> handleRequest({
    required String method,
    required String path,
    Map<String, dynamic>? body,
  }) async {
    // Latencia realista corta de red local universitaria
    await Future<void>.delayed(const Duration(milliseconds: 160));
    _requestLog.insert(0, '${DateTime.now().toIso8601String()} $method $path');
    if (_requestLog.length > 40) _requestLog.removeLast();

    if (method == 'GET' && path == '/talks') {
      // Incluye una charla adicional remota publicada por la escuela si aún no existe
      _ensureRemoteCatalogTalk();
      return MockHttpResponse(
        statusCode: 200,
        body: jsonEncode({
          'status': 'ok',
          'source': 'rest_mock_unsaac',
          'data': _talksStore.values.toList(),
        }),
      );
    }

    if ((method == 'POST' || method == 'PUT') && path.startsWith('/talks')) {
      if (body == null) {
        return MockHttpResponse(
          statusCode: 400,
          body: jsonEncode({'error': 'Payload vacío'}),
        );
      }
      final id = body['id']?.toString() ?? '';
      if (id.isEmpty) {
        return MockHttpResponse(
          statusCode: 422,
          body: jsonEncode({'error': 'id de charla requerido'}),
        );
      }
      _talksStore[id] = Map<String, dynamic>.from(body);
      return MockHttpResponse(
        statusCode: method == 'POST' ? 201 : 200,
        body: jsonEncode({'status': 'ok', 'data': _talksStore[id]}),
      );
    }

    if (method == 'GET' && (path == '/attendances' || path.startsWith('/attendances?'))) {
      final uri = Uri.parse('http://mock.local$path');
      final studentId = uri.queryParameters['student_id'];
      final talkId = uri.queryParameters['talk_id'];
      final filtered = _attendancesStore.values.where((item) {
        if (studentId != null &&
            studentId.isNotEmpty &&
            item['student_id'] != studentId) {
          return false;
        }
        if (talkId != null && talkId.isNotEmpty && item['talk_id'] != talkId) {
          return false;
        }
        return true;
      }).toList();
      return MockHttpResponse(
        statusCode: 200,
        body: jsonEncode({
          'status': 'ok',
          'data': filtered,
        }),
      );
    }

    if (method == 'POST' && path == '/attendances/sync') {
      if (body == null) {
        return MockHttpResponse(
          statusCode: 400,
          body: jsonEncode({'error': 'Payload vacío'}),
        );
      }
      final id = body['id']?.toString() ?? '';
      _attendancesStore[id] = {
        ...body,
        'synced_at': DateTime.now().toIso8601String(),
      };
      return MockHttpResponse(
        statusCode: 201,
        body: jsonEncode({'status': 'synced', 'data': _attendancesStore[id]}),
      );
    }

    if (method == 'PATCH' && path.startsWith('/attendances/') && path.endsWith('/validate')) {
      final segments = path.split('/');
      final id = segments.length >= 3 ? segments[2] : '';
      final existing = _attendancesStore[id] ?? <String, dynamic>{'id': id};
      if (body != null) {
        existing.addAll(body);
      }
      _attendancesStore[id] = existing;
      return MockHttpResponse(
        statusCode: 200,
        body: jsonEncode({'status': 'validated', 'data': existing}),
      );
    }

    return MockHttpResponse(
      statusCode: 404,
      body: jsonEncode({'error': 'Endpoint no encontrado: $method $path'}),
    );
  }

  void _ensureRemoteCatalogTalk() {
    const remoteTalkId = 'CC-2026-API-013';
    if (_talksStore.containsKey(remoteTalkId)) return;
    _talksStore[remoteTalkId] = {
      'id': remoteTalkId,
      'title': 'Observabilidad y Telemetría en la Nube con OpenTelemetry',
      'description':
          'Charla publicada vía servicio REST/JSON institucional: trazas distribuidas, métricas y monitoreo en microservicios académicos.',
      'speaker': 'Dr. Ernesto Mendoza Loayza',
      'speaker_degree': 'PhD en Sistemas Distribuidos',
      'area': 'Redes y Sistemas Distribuidos',
      'date': '2026-12-12',
      'start_time': '11:00',
      'end_time': '13:00',
      'duration_hours': 2.0,
      'location': 'Paraninfo Universitario UNSAAC',
      'capacity': 180,
      'modality': 'Presencial',
      'updated_at': DateTime.now().toIso8601String(),
      'source': 'rest_api',
    };
  }
}

class MockHttpResponse {
  const MockHttpResponse({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
}

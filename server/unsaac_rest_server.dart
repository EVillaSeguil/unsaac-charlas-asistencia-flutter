import 'dart:convert';
import 'dart:io';

/// Servidor REST/JSON local para sincronización en vivo entre múltiples
/// dispositivos (Docente Samsung + Estudiante Motorola) conectados por Hotspot/Wi-Fi.
///
/// Ejecutar en la raíz del proyecto:
///   dart run server/unsaac_rest_server.dart
Future<void> main(List<String> args) async {
  const port = 8080;
  final store = _ServerStore(dataFile: File('server/server_data.json'));
  await store.loadOrSeed();

  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  stdout.writeln('============================================================');
  stdout.writeln('  UNSAAC Charlas CC - Servidor REST/JSON en Vivo (Puerto $port)');
  stdout.writeln('============================================================');
  stdout.writeln('URLs disponibles en esta red (usa la de tu Wi-Fi / Hotspot):');

  final interfaces = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
    includeLoopback: false,
  );
  for (final iface in interfaces) {
    for (final addr in iface.addresses) {
      stdout.writeln('  -> http://${addr.address}:$port/v1  (${iface.name})');
    }
  }
  stdout.writeln('------------------------------------------------------------');
  stdout.writeln('Esperando peticiones de los dispositivos...');

  await for (final request in server) {
    await _handleRequest(request, store);
  }
}

Future<void> _handleRequest(HttpRequest request, _ServerStore store) async {
  request.response.headers.contentType = ContentType.json;
  request.response.headers.add('Access-Control-Allow-Origin', '*');
  request.response.headers.add(
    'Access-Control-Allow-Methods',
    'GET, POST, PUT, PATCH, OPTIONS',
  );
  request.response.headers.add(
    'Access-Control-Allow-Headers',
    'Content-Type, Accept, X-Client',
  );

  if (request.method == 'OPTIONS') {
    request.response.statusCode = HttpStatus.noContent;
    await request.response.close();
    return;
  }

  final rawPath = request.uri.path;
  final path = rawPath.startsWith('/v1') ? rawPath.substring(3) : rawPath;
  final method = request.method.toUpperCase();

  try {
    Map<String, dynamic>? body;
    if (method == 'POST' || method == 'PUT' || method == 'PATCH') {
      final rawBody = await utf8.decoder.bind(request).join();
      if (rawBody.trim().isNotEmpty) {
        body = jsonDecode(rawBody) as Map<String, dynamic>;
      }
    }

    if (method == 'GET' && path == '/health') {
      await _sendJson(request, 200, {
        'status': 'ok',
        'service': 'UNSAAC Charlas REST',
        'talks_count': store.talks.length,
        'attendances_count': store.attendances.length,
        'timestamp': DateTime.now().toIso8601String(),
      });
      return;
    }

    if (method == 'GET' && path == '/talks') {
      _log(method, path, 200, '${store.talks.length} charlas');
      await _sendJson(request, 200, {
        'status': 'ok',
        'source': 'lan_rest_server',
        'data': store.talks.values.toList(),
      });
      return;
    }

    if ((method == 'POST' || method == 'PUT') && path.startsWith('/talks')) {
      if (body == null || (body['id'] ?? '').toString().isEmpty) {
        await _sendJson(request, 400, {'error': 'id de charla requerido'});
        return;
      }
      final id = body['id'].toString();
      store.talks[id] = Map<String, dynamic>.from(body);
      await store.save();
      final code = method == 'POST' ? 201 : 200;
      _log(method, path, code, 'Charla guardada: $id');
      await _sendJson(request, code, {
        'status': 'ok',
        'data': store.talks[id],
      });
      return;
    }

    if (method == 'GET' && path == '/attendances') {
      final studentId = request.uri.queryParameters['student_id'];
      final talkId = request.uri.queryParameters['talk_id'];
      final filtered = store.attendances.values.where((item) {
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

      _log(method, path, 200, '${filtered.length} asistencias');
      await _sendJson(request, 200, {
        'status': 'ok',
        'data': filtered,
      });
      return;
    }

    if (method == 'POST' && path == '/attendances/sync') {
      if (body == null || (body['id'] ?? '').toString().isEmpty) {
        await _sendJson(request, 400, {'error': 'id de asistencia requerido'});
        return;
      }
      final id = body['id'].toString();
      final existing = store.attendances[id];
      final merged = <String, dynamic>{
        ...?existing,
        ...body,
        'synced_at': DateTime.now().toIso8601String(),
      };
      // Preservar validación docente si ya fue validado en servidor y el cliente reenvía pending
      if (existing != null &&
          existing['validated_at'] != null &&
          body['validated_at'] == null) {
        merged['validation_status'] = existing['validation_status'];
        merged['reviewer_note'] = existing['reviewer_note'];
        merged['validated_at'] = existing['validated_at'];
        merged['validated_by'] = existing['validated_by'];
      }
      store.attendances[id] = merged;
      await store.save();
      _log(
        method,
        path,
        201,
        'Asistencia ${merged['student_code']} -> ${merged['talk_id']} (${merged['method']})',
      );
      await _sendJson(request, 201, {
        'status': 'synced',
        'data': merged,
      });
      return;
    }

    if (method == 'PATCH' &&
        path.startsWith('/attendances/') &&
        path.endsWith('/validate')) {
      final segments = path.split('/');
      final id = segments.length >= 3 ? segments[2] : '';
      final existing = store.attendances[id] ?? <String, dynamic>{'id': id};
      if (body != null) {
        existing.addAll(body);
      }
      store.attendances[id] = existing;
      await store.save();
      _log(
        method,
        path,
        200,
        'Validación $id -> ${existing['validation_status']}',
      );
      await _sendJson(request, 200, {
        'status': 'validated',
        'data': existing,
      });
      return;
    }

    _log(method, path, 404, 'No encontrado');
    await _sendJson(request, 404, {'error': 'Ruta no encontrada: $method $path'});
  } catch (e) {
    _log(method, path, 500, 'Error: $e');
    await _sendJson(request, 500, {'error': e.toString()});
  }
}

void _log(String method, String path, int status, String detail) {
  final ts = DateTime.now().toIso8601String().substring(11, 19);
  stdout.writeln('[$ts] [$status] $method $path -> $detail');
}

Future<void> _sendJson(
  HttpRequest request,
  int statusCode,
  Map<String, dynamic> payload,
) async {
  request.response.statusCode = statusCode;
  request.response.write(jsonEncode(payload));
  await request.response.close();
}

class _ServerStore {
  _ServerStore({required this.dataFile});

  final File dataFile;
  final Map<String, Map<String, dynamic>> talks = {};
  final Map<String, Map<String, dynamic>> attendances = {};

  Future<void> loadOrSeed() async {
    if (await dataFile.exists()) {
      try {
        final raw = await dataFile.readAsString();
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final rawTalks = (decoded['talks'] as Map<String, dynamic>? ?? {});
        final rawAtts =
            (decoded['attendances'] as Map<String, dynamic>? ?? {});
        for (final entry in rawTalks.entries) {
          talks[entry.key] = Map<String, dynamic>.from(entry.value as Map);
        }
        for (final entry in rawAtts.entries) {
          attendances[entry.key] =
              Map<String, dynamic>.from(entry.value as Map);
        }
        stdout.writeln(
          'Estado cargado desde ${dataFile.path}: ${talks.length} charlas, ${attendances.length} asistencias.',
        );
        return;
      } catch (e) {
        stdout.writeln('No se pudo leer ${dataFile.path}, reiniciando: $e');
      }
    }

    // Semilla inicial con charla remota de ejemplo
    const remoteTalkId = 'CC-2026-API-013';
    talks[remoteTalkId] = {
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
    await save();
  }

  Future<void> save() async {
    if (!await dataFile.parent.exists()) {
      await dataFile.parent.create(recursive: true);
    }
    await dataFile.writeAsString(
      jsonEncode({
        'talks': talks,
        'attendances': attendances,
      }),
    );
  }
}

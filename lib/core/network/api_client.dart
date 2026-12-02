import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../errors/exceptions.dart';
import 'mock_api_server.dart';
import 'network_info.dart';

/// Cliente REST/JSON con verificación de conectividad real y fallback controlado
/// a [MockApiServer] cuando el servidor remoto institucional no es alcanzable.
class ApiClient {
  ApiClient({
    required this._networkInfo,
    required this._mockServer,
    http.Client? httpClient,
    this.useMockFallback = true,
  }) : _httpClient = httpClient ?? http.Client();

  final NetworkInfo _networkInfo;
  final MockApiServer _mockServer;
  final http.Client _httpClient;
  final bool useMockFallback;

  Future<Map<String, dynamic>> getJson(String path) async {
    return _request(method: 'GET', path: path);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    return _request(method: 'POST', path: path, body: body);
  }

  Future<Map<String, dynamic>> putJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    return _request(method: 'PUT', path: path, body: body);
  }

  Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    return _request(method: 'PATCH', path: path, body: body);
  }

  Future<Map<String, dynamic>> _request({
    required String method,
    required String path,
    Map<String, dynamic>? body,
  }) async {
    final connected = await _networkInfo.isConnected;
    if (!connected) {
      throw const NetworkException(
        'Sin conexión a internet. La operación permanecerá guardada localmente.',
      );
    }

    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'X-Client': 'UNSAAC-Charlas-Flutter/1.0',
    };

    try {
      late http.Response response;
      switch (method) {
        case 'GET':
          response = await _httpClient
              .get(uri, headers: headers)
              .timeout(AppConfig.apiTimeout);
        case 'POST':
          response = await _httpClient
              .post(uri, headers: headers, body: jsonEncode(body))
              .timeout(AppConfig.apiTimeout);
        case 'PUT':
          response = await _httpClient
              .put(uri, headers: headers, body: jsonEncode(body))
              .timeout(AppConfig.apiTimeout);
        case 'PATCH':
          response = await _httpClient
              .patch(uri, headers: headers, body: jsonEncode(body))
              .timeout(AppConfig.apiTimeout);
        default:
          throw ServerException('Método HTTP no soportado: $method');
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      if (useMockFallback) {
        return await _executeFallback(method: method, path: path, body: body);
      }
      throw ServerException(
        'Error del servidor REST (${response.statusCode})',
        statusCode: response.statusCode,
      );
    } on SocketException {
      if (useMockFallback) {
        return await _executeFallback(method: method, path: path, body: body);
      }
      throw const NetworkException('No se pudo conectar al servidor REST.');
    } on TimeoutException {
      if (useMockFallback) {
        return await _executeFallback(method: method, path: path, body: body);
      }
      throw const NetworkException('Tiempo de espera agotado al consultar REST.');
    } on http.ClientException {
      if (useMockFallback) {
        return await _executeFallback(method: method, path: path, body: body);
      }
      throw const NetworkException('Error de transporte HTTP con el servidor REST.');
    }
  }

  Future<Map<String, dynamic>> _executeFallback({
    required String method,
    required String path,
    Map<String, dynamic>? body,
  }) async {
    final mockResponse = await _mockServer.handleRequest(
      method: method,
      path: path,
      body: body,
    );
    if (mockResponse.statusCode >= 200 && mockResponse.statusCode < 300) {
      return jsonDecode(mockResponse.body) as Map<String, dynamic>;
    }
    throw ServerException(
      'Error en servicio REST fallback (${mockResponse.statusCode})',
      statusCode: mockResponse.statusCode,
    );
  }

  void dispose() {
    _httpClient.close();
  }
}

/// Excepciones de capa Data / infraestructura.
sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CacheException extends AppException {
  const CacheException(super.message);
}

class ServerException extends AppException {
  const ServerException(super.message, {this.statusCode});

  final int? statusCode;
}

class NetworkException extends AppException {
  const NetworkException(super.message);
}

class AuthException extends AppException {
  const AuthException(super.message);
}

class QrException extends AppException {
  const QrException(super.message);
}

class CsvException extends AppException {
  const CsvException(super.message);
}

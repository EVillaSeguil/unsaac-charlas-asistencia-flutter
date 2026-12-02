/// Configuración global de la aplicación UNSAAC Charlas CC.
class AppConfig {
  AppConfig._();

  static const String appName = 'UNSAAC Charlas CC';
  static const String universityName =
      'Universidad Nacional de San Antonio Abad del Cusco';
  static const String schoolName =
      'Escuela Profesional de Ingeniería Informática y de Sistemas';
  static const String courseName = 'Desarrollo de Software II';

  /// Ruta del catálogo inicial CSV incluido en assets.
  static const String initialTalksCsvAsset = 'assets/charlas_cc_unsaac.csv';

  /// URL base del servicio REST/JSON institucional.
  /// Cuando el servidor externo no está disponible, [ApiClient] activa el
  /// fallback REST mock para garantizar continuidad y pruebas sin backend externo.
  static const String apiBaseUrl = 'https://api.infosistemas.unsaac.edu.pe/v1';

  static const Duration apiTimeout = Duration(seconds: 6);

  /// Duración de validez de cada código QR dinámico generado por el docente.
  static const int qrRotationSeconds = 30;

  /// Ventana adicional de gracia para escaneos ocurridos justo al rotar el QR.
  static const int qrGraceSeconds = 20;

  /// Clave secreta para firma HMAC-SHA256 de tokens QR dinámicos.
  static const String qrHmacSecret = 'UNSAAC_FIIS_CC_2026_HMAC_SECRET_KEY';

  /// Meta recomendada de horas académicas por ciclo.
  static const double targetCycleHours = 20.0;
}

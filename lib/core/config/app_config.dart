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

  /// URL base del servicio REST/JSON (servidor LAN/Hotspot o institucional).
  /// Configurable en tiempo de ejecución desde la pantalla de Sincronización.
  /// Cuando no es alcanzable, [ApiClient] activa el fallback REST mock.
  static const String apiBaseUrl = 'http://10.20.94.52:8080/v1';

  static const String apiBaseUrlPrefsKey = 'custom_api_base_url';

  static const Duration apiTimeout = Duration(seconds: 4);

  /// Duración de validez de cada código QR dinámico generado por el docente.
  static const int qrRotationSeconds = 30;

  /// Ventana adicional de gracia para escaneos ocurridos justo al rotar el QR.
  static const int qrGraceSeconds = 20;

  /// Clave secreta para firma HMAC-SHA256 de tokens QR dinámicos.
  static const String qrHmacSecret = 'UNSAAC_FIIS_CC_2026_HMAC_SECRET_KEY';

  /// Meta recomendada de horas académicas por ciclo.
  static const double targetCycleHours = 20.0;
}

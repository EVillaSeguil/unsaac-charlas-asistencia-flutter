import 'dart:convert';
import 'dart:math';

import '../config/app_config.dart';
import '../errors/exceptions.dart';
import 'security_utils.dart';

/// Token dinámico firmado que representa un QR válido emitido para una charla.
class DynamicQrPayload {
  const DynamicQrPayload({
    required this.talkId,
    required this.nonce,
    required this.issuedAtEpochSec,
    required this.expiresAtEpochSec,
    required this.shortCode,
    required this.signature,
  });

  final String talkId;
  final String nonce;
  final int issuedAtEpochSec;
  final int expiresAtEpochSec;
  final String shortCode;
  final String signature;

  bool get isExpired {
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return nowSec > (expiresAtEpochSec + AppConfig.qrGraceSeconds);
  }

  int get remainingSeconds {
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return max(0, expiresAtEpochSec - nowSec);
  }

  String toJsonString() => jsonEncode({
        'v': 1,
        'talkId': talkId,
        'nonce': nonce,
        'iat': issuedAtEpochSec,
        'exp': expiresAtEpochSec,
        'code': shortCode,
        'sig': signature,
      });

  /// Código compacto para ingreso manual en pruebas sin cámara o emulador.
  String toCompactCode() => '$talkId|$issuedAtEpochSec|$expiresAtEpochSec|$nonce|$shortCode|$signature';
}

/// Resultado de validar un QR escaneado o código manual.
class VerifiedQrResult {
  const VerifiedQrResult({
    required this.talkId,
    required this.shortCode,
    required this.issuedAt,
    required this.expiresAt,
    required this.rawToken,
  });

  final String talkId;
  final String shortCode;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final String rawToken;
}

/// Servicio criptográfico para emisión y validación offline/online de códigos QR dinámicos.
class QrTokenService {
  QrTokenService({Random? random}) : _random = random ?? Random.secure();

  final Random _random;

  DynamicQrPayload generateToken({
    required String talkId,
    DateTime? now,
    int validSeconds = AppConfig.qrRotationSeconds,
  }) {
    final current = now ?? DateTime.now();
    final iat = current.millisecondsSinceEpoch ~/ 1000;
    final exp = iat + validSeconds;
    final nonce = List.generate(
      6,
      (_) => _random.nextInt(36).toRadixString(36).toUpperCase(),
    ).join();

    final canonical = '$talkId|$iat|$exp|$nonce';
    final sig = SecurityUtils.computeHmac(canonical, AppConfig.qrHmacSecret);
    final shortCode = 'QR-${sig.substring(0, 6)}';

    return DynamicQrPayload(
      talkId: talkId,
      nonce: nonce,
      issuedAtEpochSec: iat,
      expiresAtEpochSec: exp,
      shortCode: shortCode,
      signature: sig,
    );
  }

  VerifiedQrResult verifyRawQr(String rawInput, {DateTime? now}) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      throw const QrException('El código QR está vacío.');
    }

    String talkId;
    int iat;
    int exp;
    String nonce;
    String shortCode;
    String sig;

    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed) as Map<String, dynamic>;
        talkId = (decoded['talkId'] ?? '').toString();
        iat = (decoded['iat'] as num).toInt();
        exp = (decoded['exp'] as num).toInt();
        nonce = (decoded['nonce'] ?? '').toString();
        shortCode = (decoded['code'] ?? '').toString();
        sig = (decoded['sig'] ?? '').toString();
      } catch (_) {
        throw const QrException(
          'Formato de código QR no reconocido para UNSAAC Charlas.',
        );
      }
    } else if (trimmed.contains('|')) {
      final parts = trimmed.split('|');
      if (parts.length != 6) {
        throw const QrException('Código compacto de asistencia inválido.');
      }
      talkId = parts[0];
      iat = int.tryParse(parts[1]) ?? 0;
      exp = int.tryParse(parts[2]) ?? 0;
      nonce = parts[3];
      shortCode = parts[4];
      sig = parts[5];
    } else {
      throw const QrException(
        'El código escaneado no pertenece a una charla de la UNSAAC.',
      );
    }

    if (talkId.isEmpty || nonce.isEmpty || sig.isEmpty || iat <= 0 || exp <= 0) {
      throw const QrException('Datos incompletos en el código QR.');
    }

    final canonical = '$talkId|$iat|$exp|$nonce';
    final expectedSig = SecurityUtils.computeHmac(
      canonical,
      AppConfig.qrHmacSecret,
    );
    if (sig != expectedSig) {
      throw const QrException(
        'Firma de seguridad inválida. Solicita al ponente proyectar el QR vigente.',
      );
    }

    final currentSec = (now ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
    if (currentSec > exp + AppConfig.qrGraceSeconds) {
      throw const QrException(
        'El código QR dinámico ha expirado. Escanea el nuevo QR en pantalla.',
      );
    }

    return VerifiedQrResult(
      talkId: talkId,
      shortCode: shortCode,
      issuedAt: DateTime.fromMillisecondsSinceEpoch(iat * 1000),
      expiresAt: DateTime.fromMillisecondsSinceEpoch(exp * 1000),
      rawToken: trimmed,
    );
  }
}

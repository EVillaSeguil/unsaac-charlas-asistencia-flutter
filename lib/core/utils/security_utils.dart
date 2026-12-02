import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Utilidades criptográficas para hash de contraseñas y firma HMAC de tokens QR.
class SecurityUtils {
  SecurityUtils._();

  static String hashPassword(String rawPassword, {String salt = 'unsaac_fiis_2026'}) {
    final bytes = utf8.encode('$salt::$rawPassword');
    return sha256.convert(bytes).toString();
  }

  static bool verifyPassword(String rawPassword, String expectedHash) {
    return hashPassword(rawPassword) == expectedHash;
  }

  static String computeHmac(String payload, String secret) {
    final key = utf8.encode(secret);
    final data = utf8.encode(payload);
    final hmacSha256 = Hmac(sha256, key);
    return hmacSha256.convert(data).toString().substring(0, 16).toUpperCase();
  }
}

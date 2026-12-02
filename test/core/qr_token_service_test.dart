import 'package:flutter_test/flutter_test.dart';
import 'package:unsaac_charlas_asistencia/core/errors/exceptions.dart';
import 'package:unsaac_charlas_asistencia/core/utils/qr_token_service.dart';

void main() {
  group('QrTokenService', () {
    final service = QrTokenService();

    test('genera y verifica un token QR en formato JSON y compacto', () {
      final now = DateTime.now();
      final payload = service.generateToken(talkId: 'CC-2026-001', now: now);

      final fromJson = service.verifyRawQr(payload.toJsonString(), now: now);
      expect(fromJson.talkId, 'CC-2026-001');
      expect(fromJson.shortCode, payload.shortCode);

      final fromCompact = service.verifyRawQr(payload.toCompactCode(), now: now);
      expect(fromCompact.talkId, 'CC-2026-001');
      expect(fromCompact.shortCode, payload.shortCode);
    });

    test('rechaza un token QR con firma HMAC adulterada', () {
      final now = DateTime.now();
      final payload = service.generateToken(talkId: 'CC-2026-002', now: now);
      final tampered = payload.toCompactCode().replaceRange(
            payload.toCompactCode().length - 4,
            null,
            'XXXX',
          );

      expect(
        () => service.verifyRawQr(tampered, now: now),
        throwsA(isA<QrException>()),
      );
    });

    test('rechaza un token QR expirado fuera de la ventana de gracia', () {
      final issuedAt = DateTime.now().subtract(const Duration(minutes: 5));
      final payload = service.generateToken(
        talkId: 'CC-2026-003',
        now: issuedAt,
        validSeconds: 30,
      );

      expect(
        () => service.verifyRawQr(payload.toJsonString(), now: DateTime.now()),
        throwsA(isA<QrException>()),
      );
    });
  });
}

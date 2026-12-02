import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/config/app_theme.dart';
import '../providers/attendance_provider.dart';

class QrScannerPage extends ConsumerStatefulWidget {
  const QrScannerPage({super.key});

  @override
  ConsumerState<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends ConsumerState<QrScannerPage> {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final _manualTokenController = TextEditingController();
  bool _isProcessing = false;
  bool _torchEnabled = false;

  @override
  void dispose() {
    _scannerController.dispose();
    _manualTokenController.dispose();
    super.dispose();
  }

  Future<void> _handleQrValue(String rawValue) async {
    if (_isProcessing || rawValue.trim().isEmpty) return;
    setState(() => _isProcessing = true);

    try {
      final attendance = await ref
          .read(studentAttendanceProvider.notifier)
          .registerQr(rawValue);
      if (!mounted) return;

      final syncMsg = attendance.syncStatus.isPending
          ? 'Guardado en SQLite (pendiente de sincronización al recuperar red).'
          : 'Sincronizado con el servidor REST.';

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(
            Icons.verified_rounded,
            color: AppTheme.successGreen,
            size: 44,
          ),
          title: const Text('¡Asistencia Registrada!'),
          content: Text(
            'Charla: ${attendance.talkTitle}\n'
            'Horas acreditadas: ${attendance.talkHours} h\n'
            'Token: ${attendance.qrToken ?? '-'}\n\n$syncMsg',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Aceptar'),
            ),
          ],
        ),
      );
      _manualTokenController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.dangerRed,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SizedBox(
                  height: 290,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(
                        controller: _scannerController,
                        onDetect: (capture) {
                          for (final barcode in capture.barcodes) {
                            final value = barcode.rawValue;
                            if (value != null && value.isNotEmpty) {
                              _handleQrValue(value);
                              break;
                            }
                          }
                        },
                        errorBuilder: (context, error) {
                          return Container(
                            color: const Color(0xFF1E1B1C),
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.videocam_off_outlined,
                                  color: Colors.white70,
                                  size: 42,
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Cámara no disponible en este entorno',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Puedes probar la validación criptográfica pegando el token QR generado por el docente aquí abajo.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      IgnorePointer(
                        child: Center(
                          child: Container(
                            width: 190,
                            height: 190,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: AppTheme.secondaryGold,
                                width: 3,
                              ),
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                      ),
                      if (_isProcessing)
                        Container(
                          color: Colors.black54,
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.qr_code_scanner_rounded,
                        size: 18,
                        color: AppTheme.primaryCrimson,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Apunta al código QR proyectado por el docente',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Linterna',
                        onPressed: () async {
                          try {
                            await _scannerController.toggleTorch();
                            setState(() => _torchEnabled = !_torchEnabled);
                          } catch (_) {}
                        },
                        icon: Icon(
                          _torchEnabled
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cambiar cámara',
                        onPressed: () async {
                          try {
                            await _scannerController.switchCamera();
                          } catch (_) {}
                        },
                        icon: const Icon(Icons.cameraswitch_outlined),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Validación por Token QR (Modo Emulador / Respaldo)',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Si estás probando en emulador o en un solo equipo, copia el token desde la vista del Docente y pégalo aquí.',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _manualTokenController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Token QR compacto o JSON',
                      hintText: 'CC-2026-001|...|QR-XXXXXX|...',
                      suffixIcon: IconButton(
                        tooltip: 'Pegar desde portapapeles',
                        icon: const Icon(Icons.content_paste_go_rounded),
                        onPressed: () async {
                          final data =
                              await Clipboard.getData(Clipboard.kTextPlain);
                          if (data?.text != null) {
                            _manualTokenController.text = data!.text!;
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _isProcessing
                        ? null
                        : () => _handleQrValue(_manualTokenController.text),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Validar Token y Registrar Asistencia'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    // Si fue abierto mediante Navigator.push muestra Scaffold con AppBar
    if (ModalRoute.of(context)?.canPop ?? false) {
      return Scaffold(
        appBar: AppBar(title: const Text('Escanear QR de Asistencia')),
        body: content,
      );
    }
    return content;
  }
}

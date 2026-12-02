import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_theme.dart';
import '../../../../core/di/app_providers.dart';
import '../../../../core/utils/qr_token_service.dart';
import '../../domain/entities/talk_entity.dart';
import '../providers/talks_provider.dart';

class AdminQrBroadcastPage extends ConsumerStatefulWidget {
  const AdminQrBroadcastPage({super.key, this.initialTalkId});

  final String? initialTalkId;

  @override
  ConsumerState<AdminQrBroadcastPage> createState() =>
      _AdminQrBroadcastPageState();
}

class _AdminQrBroadcastPageState extends ConsumerState<AdminQrBroadcastPage> {
  String? _selectedTalkId;
  DynamicQrPayload? _currentQr;
  Timer? _countdownTimer;
  int _secondsLeft = AppConfig.qrRotationSeconds;

  @override
  void initState() {
    super.initState();
    _selectedTalkId = widget.initialTalkId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureTalkAndGenerate();
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _ensureTalkAndGenerate() {
    final talks = ref.read(talksProvider).allTalksForFacets;
    if (talks.isEmpty) return;
    _selectedTalkId ??= talks.first.id;
    _regenerateQr();
  }

  void _regenerateQr() {
    if (_selectedTalkId == null) return;
    final tokenService = ref.read(qrTokenServiceProvider);
    final payload = tokenService.generateToken(talkId: _selectedTalkId!);
    setState(() {
      _currentQr = payload;
      _secondsLeft = AppConfig.qrRotationSeconds;
    });

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        _regenerateQr();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final talks = ref.watch(talksProvider).allTalksForFacets;
    final nearbyService = ref.watch(nearbyBroadcastServiceProvider);

    if (talks.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('No hay charlas disponibles para emitir QR.')),
      );
    }

    final effectiveId = talks.any((t) => t.id == _selectedTalkId)
        ? _selectedTalkId!
        : talks.first.id;
    if (_currentQr == null || _currentQr!.talkId != effectiveId) {
      _selectedTalkId = effectiveId;
      WidgetsBinding.instance.addPostFrameCallback((_) => _regenerateQr());
    }

    final selectedTalk = talks.firstWhere((t) => t.id == effectiveId);
    final isBleActive = nearbyService.isBroadcasting(selectedTalk.id);

    final content = SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Charla activa para validación',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedTalk.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.event_note_outlined),
                    ),
                    items: talks
                        .map(
                          (TalkEntity t) => DropdownMenuItem<String>(
                            value: t.id,
                            child: Text(
                              '${t.id} • ${t.title}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedTalkId = val);
                        _regenerateQr();
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (_currentQr != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          color: AppTheme.primaryCrimson,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'QR Dinámico Firmado (HMAC-SHA256)',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _secondsLeft <= 7
                                ? AppTheme.warningAmber.withValues(alpha: 0.16)
                                : AppTheme.successGreen.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_secondsLeft}s',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _secondsLeft <= 7
                                  ? AppTheme.warningAmber
                                  : AppTheme.successGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: _secondsLeft / AppConfig.qrRotationSeconds,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(6),
                      color: AppTheme.primaryCrimson,
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: QrImageView(
                        data: _currentQr!.toJsonString(),
                        version: QrVersions.auto,
                        size: 220,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: AppTheme.primaryDark,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Código de sesión: ${_currentQr!.shortCode}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rota automáticamente cada ${AppConfig.qrRotationSeconds}s para evitar capturas compartidas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _regenerateQr,
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Regenerar QR'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(
                                  text: _currentQr!.toCompactCode(),
                                ),
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Token QR copiado para prueba manual en estudiante.',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            label: const Text('Copiar Token'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isBleActive
                            ? Icons.bluetooth_searching_rounded
                            : Icons.bluetooth_disabled_rounded,
                        color: isBleActive
                            ? AppTheme.infoBlue
                            : Colors.grey.shade600,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Emisión Bluetooth / Proximidad (Opcional)',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              isBleActive
                                  ? 'Modo visibilidad activo en ${selectedTalk.location}.'
                                  : 'Activa visibilidad para que estudiantes cercanos registren asistencia.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: isBleActive,
                        onChanged: (enable) {
                          setState(() {
                            if (enable) {
                              nearbyService.startBroadcast(
                                talkId: selectedTalk.id,
                                talkTitle: selectedTalk.title,
                                speaker: selectedTalk.speaker,
                                location: selectedTalk.location,
                              );
                            } else {
                              nearbyService.stopBroadcast(selectedTalk.id);
                            }
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.initialTalkId != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Emitir QR y Proximidad')),
        body: content,
      );
    }
    return content;
  }
}

import 'dart:async';

/// Señal de proximidad emitida por un docente/ponente (Bluetooth BLE / Nearby).
class NearbyTalkBeacon {
  const NearbyTalkBeacon({
    required this.talkId,
    required this.talkTitle,
    required this.speaker,
    required this.location,
    required this.rssi,
    required this.beaconToken,
    required this.startedAt,
  });

  final String talkId;
  final String talkTitle;
  final String speaker;
  final String location;
  final int rssi;
  final String beaconToken;
  final DateTime startedAt;
}

/// Servicio de emisión y detección cercana (Bluetooth/Proximidad).
/// Proporciona una interfaz desacoplada y una simulación determinística en
/// dispositivo para pruebas en auditorio o emulador sin hardware BLE dedicado.
class NearbyBroadcastService {
  final Map<String, NearbyTalkBeacon> _activeBeacons = {};
  final _controller = StreamController<List<NearbyTalkBeacon>>.broadcast();

  Stream<List<NearbyTalkBeacon>> get beaconsStream => _controller.stream;

  List<NearbyTalkBeacon> get activeBeacons =>
      List.unmodifiable(_activeBeacons.values);

  bool isBroadcasting(String talkId) => _activeBeacons.containsKey(talkId);

  void startBroadcast({
    required String talkId,
    required String talkTitle,
    required String speaker,
    required String location,
  }) {
    final beacon = NearbyTalkBeacon(
      talkId: talkId,
      talkTitle: talkTitle,
      speaker: speaker,
      location: location,
      rssi: -52,
      beaconToken: 'BLE-UNSAAC-${talkId.replaceAll('-', '')}',
      startedAt: DateTime.now(),
    );
    _activeBeacons[talkId] = beacon;
    _controller.add(activeBeacons);
  }

  void stopBroadcast(String talkId) {
    _activeBeacons.remove(talkId);
    _controller.add(activeBeacons);
  }

  void dispose() {
    _controller.close();
  }
}

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Monitor de conectividad física + soporte de simulación Offline-First para demostraciones.
class NetworkInfo {
  NetworkInfo({
    Connectivity? connectivity,
    this._platformConnectionChecker,
    this._platformConnectionStream,
  }) : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  final Future<bool> Function()? _platformConnectionChecker;
  final Stream<bool>? _platformConnectionStream;
  final _simulatedOfflineController = StreamController<bool>.broadcast();
  bool _simulatedOffline = false;

  bool get isSimulatedOffline => _simulatedOffline;

  void setSimulatedOffline(bool value) {
    if (_simulatedOffline == value) return;
    _simulatedOffline = value;
    _simulatedOfflineController.add(value);
  }

  Future<bool> get isConnected async {
    if (_simulatedOffline) return false;
    if (_platformConnectionChecker != null) {
      return _platformConnectionChecker();
    }
    try {
      final results = await _connectivity.checkConnectivity();
      return _hasNetwork(results);
    } catch (_) {
      return false;
    }
  }

  /// Emite `true` cuando hay conexión efectiva y `false` en modo offline.
  Stream<bool> get onConnectionStatusChanged async* {
    yield await isConnected;
    final controller = StreamController<bool>();

    StreamSubscription<dynamic>? sub1;
    if (_platformConnectionStream != null) {
      sub1 = _platformConnectionStream.listen((connected) {
        controller.add(!_simulatedOffline && connected);
      });
    } else if (_platformConnectionChecker == null) {
      sub1 = _connectivity.onConnectivityChanged.listen((results) {
        controller.add(!_simulatedOffline && _hasNetwork(results));
      });
    }

    final sub2 = _simulatedOfflineController.stream.listen((simOffline) async {
      if (simOffline) {
        controller.add(false);
      } else {
        controller.add(await isConnected);
      }
    });

    try {
      yield* controller.stream.distinct();
    } finally {
      await sub1?.cancel();
      await sub2.cancel();
      await controller.close();
    }
  }

  bool _hasNetwork(List<ConnectivityResult> results) {
    return results.any(
      (r) =>
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.ethernet ||
          r == ConnectivityResult.vpn,
    );
  }

  void dispose() {
    _simulatedOfflineController.close();
  }
}

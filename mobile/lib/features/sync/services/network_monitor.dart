import 'package:connectivity_plus/connectivity_plus.dart';

/// Monitors network connectivity and exposes an online/offline [Stream<bool>].
class NetworkMonitor {
  final Connectivity _connectivity;

  NetworkMonitor({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  /// Emits `true` when online, `false` when offline.
  Stream<bool> get onlineStream => _connectivity.onConnectivityChanged.map(
        (result) => result != ConnectivityResult.none,
      );

  /// Returns the current online status as a one-shot check.
  Future<bool> isOnline() async {
    final result = await _connectivity.checkConnectivity();
    return result != ConnectivityResult.none;
  }
}

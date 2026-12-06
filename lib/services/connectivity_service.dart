import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Watches whether the device has a network interface.
///
/// A connected interface does not prove that sirajmuslim.com is reachable.
/// WebView errors are classified separately.
class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  final ValueNotifier<bool> online = ValueNotifier<bool>(true);
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  Future<void> start() async {
    online.value = _isOnline(await _connectivity.checkConnectivity());
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      online.value = _isOnline(results);
    });
  }

  Future<bool> refresh() async {
    online.value = _isOnline(await _connectivity.checkConnectivity());
    return online.value;
  }

  void dispose() {
    _subscription?.cancel();
    online.dispose();
  }

  static bool _isOnline(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }
}

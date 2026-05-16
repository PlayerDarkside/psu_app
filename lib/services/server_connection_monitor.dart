import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_service.dart';

enum ServerConnectionStatus { unknown, connected, disconnected, restored }

class ServerConnectionMonitor extends ValueNotifier<ServerConnectionStatus> {
  ServerConnectionMonitor._() : super(ServerConnectionStatus.unknown);

  static final ServerConnectionMonitor instance = ServerConnectionMonitor._();

  static const Duration _checkInterval = Duration(seconds: 5);
  static const Duration _requestTimeout = Duration(seconds: 3);
  static const Duration _restoredVisibleDuration = Duration(seconds: 3);

  Timer? _checkTimer;
  Timer? _restoredTimer;
  bool? _wasReachable;
  bool _isChecking = false;

  void start() {
    if (_checkTimer != null) {
      return;
    }

    _checkNow();
    _checkTimer = Timer.periodic(_checkInterval, (_) => _checkNow());
  }

  Future<void> _checkNow() async {
    if (_isChecking) {
      return;
    }

    _isChecking = true;

    final isReachable = await _pingServer();
    final wasReachable = _wasReachable;
    _wasReachable = isReachable;

    if (!isReachable) {
      _restoredTimer?.cancel();
      value = ServerConnectionStatus.disconnected;
    } else if (wasReachable == false) {
      value = ServerConnectionStatus.restored;
      _restoredTimer?.cancel();
      _restoredTimer = Timer(_restoredVisibleDuration, () {
        if (_wasReachable == true) {
          value = ServerConnectionStatus.connected;
        }
      });
    } else if (value == ServerConnectionStatus.unknown) {
      value = ServerConnectionStatus.connected;
    }

    _isChecking = false;
  }

  Future<bool> _pingServer() async {
    try {
      await http.get(Uri.parse(ApiService.baseUrl)).timeout(_requestTimeout);
      return true;
    } on Object {
      return false;
    }
  }

  @override
  void dispose() {
    _checkTimer?.cancel();
    _restoredTimer?.cancel();
    super.dispose();
  }
}

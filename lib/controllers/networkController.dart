import 'dart:async';
import 'package:flutter/material.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';

class NetworkConnection with ChangeNotifier {
  late StreamSubscription<InternetConnectionStatus> _listener;
  bool _isConnected = false;

  bool get isConnected => _isConnected;

  NetworkConnection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeConnection();
    });
  }

  void _initializeConnection() {
    _listener = InternetConnectionChecker().onStatusChange.listen((status) {
      _isConnected = (status == InternetConnectionStatus.connected);
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _listener.cancel();
    super.dispose();
  }
}

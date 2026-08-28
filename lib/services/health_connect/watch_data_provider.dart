// Owner: Salman (watch-salman branch)
// Part of GWEN — SIH 2026
// ──────────────────────────────────────────────
// SAMEER — this is the only file you need to import
// Usage:
//   final provider = WatchDataProvider(useMock: true);
//   await provider.initialize();
//   provider.stream.listen((reading) { ... });
// 
// Switch to real data when watch testing confirmed:
//   WatchDataProvider(useMock: false)
// ──────────────────────────────────────────────

import 'dart:async';

import '../../models/contracts.dart';
import 'mock_watch_service.dart';
import 'real_watch_service.dart';

class WatchDataProvider {
  final bool useMock;
  
  MockWatchService? _mockService;
  RealWatchService? _realService;
  StreamSubscription<WatchReading>? _subscription;
  
  WatchReading? latestReading;
  bool isHealthConnectAvailable = false;

  WatchDataProvider({this.useMock = true});

  Stream<WatchReading> get stream {
    if (useMock) {
      _mockService ??= MockWatchService();
      return _mockService!.watchStream;
    } else {
      _realService ??= RealWatchService();
      return _realService!.watchStream;
    }
  }

  Future<void> initialize() async {
    if (useMock) {
      _mockService ??= MockWatchService();
      _subscription = _mockService!.watchStream.listen((reading) {
        latestReading = reading;
      });
    } else {
      _realService ??= RealWatchService();
      final permissionsGranted = await _realService!.requestPermissions();
      isHealthConnectAvailable = permissionsGranted;
      
      if (permissionsGranted) {
        _subscription = _realService!.watchStream.listen((reading) {
          latestReading = reading;
        });
      } else {
        // Emit one fallback reading so Sameer is not left waiting
        latestReading = WatchReading(
          heartRate: -1,
          spO2: -1.0,
          activityLevel: "unknown",
          sleepScore: -1.0,
          timestamp: DateTime.now(),
        );
      }
    }
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _mockService?.dispose();
    _mockService = null;
    _realService?.dispose();
    _realService = null;
  }
}

// Owner: Salman (watch-salman branch)
// Part of GWEN — SIH 2026
// MOCK SERVICE — fake data for development
// Replace with RealWatchService when real watch is confirmed working

import 'dart:async';
import 'dart:math';

import '../../models/contracts.dart';

class MockWatchService {
  final _random = Random();
  final _activityLevels = ['rest', 'light', 'moderate'];
  int _activityIndex = 0;
  StreamController<WatchReading>? _controller;

  Stream<WatchReading> get watchStream {
    _controller ??= StreamController<WatchReading>(
      onListen: () {
        _controller!.addStream(_generateReadings());
      },
      onCancel: () {
        _controller = null;
      },
    );
    return _controller!.stream;
  }

  Stream<WatchReading> _generateReadings() {
    return Stream.periodic(
      const Duration(seconds: 5),
      (_) {
        final reading = WatchReading(
          heartRate: _random.nextInt(95 - 68 + 1) + 68,
          spO2: 96.0 + _random.nextDouble() * (99.0 - 96.0),
          activityLevel: _activityLevels[_activityIndex],
          sleepScore: 72.0,
          timestamp: DateTime.now(),
        );
        
        _activityIndex = (_activityIndex + 1) % _activityLevels.length;
        
        return reading;
      },
    );
  }

  void dispose() {
    _controller?.close();
    _controller = null;
  }
}

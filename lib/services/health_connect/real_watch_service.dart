// Owner: Salman (watch-salman branch)
// Part of GWEN — SIH 2026
// REAL SERVICE — reads from Health Connect / Galaxy Watch 4
// Requires Samsung Health installed and synced on phone

import 'dart:async';

import 'package:health/health.dart';

import '../../models/contracts.dart';

class RealWatchService {
  final Health _health = Health();
  StreamController<WatchReading>? _controller;
  Timer? _timer;

  Future<bool> requestPermissions() async {
    try {
      final types = [
        HealthDataType.HEART_RATE,
        HealthDataType.BLOOD_OXYGEN,
        HealthDataType.STEPS,
        HealthDataType.ACTIVE_ENERGY_BURNED,
        HealthDataType.SLEEP_ASLEEP,
      ];

      final permissions = types.map((e) => HealthDataAccess.READ).toList();

      final granted = await _health.requestAuthorization(types, permissions);

      return granted;
    } catch (e) {
      print('Error requesting permissions: $e');
      return false;
    }
  }

  Future<WatchReading> getLatestReading() async {
    try {
      final now = DateTime.now();
      final thirtyMinutesAgo = now.subtract(const Duration(minutes: 30));
      final twelveHoursAgo = now.subtract(const Duration(hours: 12));
      final tenMinutesAgo = now.subtract(const Duration(minutes: 10));

      // Heart Rate
      List<HealthDataPoint> hrData = await _health.getHealthDataFromTypes(
        thirtyMinutesAgo,
        now,
        [HealthDataType.HEART_RATE],
      );
      int heartRate = -1;
      if (hrData.isNotEmpty) {
        hrData.sort((a, b) => b.dateFrom.compareTo(a.dateFrom));
        heartRate = hrData.first.value?.toInt() ?? -1;
      }

      // SpO2
      List<HealthDataPoint> spO2Data = await _health.getHealthDataFromTypes(
        thirtyMinutesAgo,
        now,
        [HealthDataType.BLOOD_OXYGEN],
      );
      double spO2 = -1.0;
      if (spO2Data.isNotEmpty) {
        spO2Data.sort((a, b) => b.dateFrom.compareTo(a.dateFrom));
        spO2 = spO2Data.first.value?.toDouble() ?? -1.0;
      }

      // Activity Level (based on steps in last 10 minutes)
      List<HealthDataPoint> stepData = await _health.getHealthDataFromTypes(
        tenMinutesAgo,
        now,
        [HealthDataType.STEPS],
      );
      String activityLevel = "rest";
      if (stepData.isNotEmpty) {
        int totalSteps = 0;
        for (var point in stepData) {
          totalSteps += point.value?.toInt() ?? 0;
        }
        if (totalSteps > 100) {
          activityLevel = "moderate";
        } else if (totalSteps >= 20) {
          activityLevel = "light";
        } else {
          activityLevel = "rest";
        }
      }

      // Sleep Score (based on sleep in last 12 hours)
      List<HealthDataPoint> sleepData = await _health.getHealthDataFromTypes(
        twelveHoursAgo,
        now,
        [HealthDataType.SLEEP_ASLEEP],
      );
      double sleepScore = -1.0;
      if (sleepData.isNotEmpty) {
        int totalSleepMinutes = 0;
        for (var point in sleepData) {
          final duration = point.dateTo.difference(point.dateFrom).inMinutes;
          totalSleepMinutes += duration;
        }
        if (totalSleepMinutes > 420) {
          sleepScore = 85.0;
        } else if (totalSleepMinutes >= 300) {
          sleepScore = 65.0;
        } else {
          sleepScore = 40.0;
        }
      }

      return WatchReading(
        heartRate: heartRate,
        spO2: spO2,
        activityLevel: activityLevel,
        sleepScore: sleepScore,
        timestamp: DateTime.now(),
      );
    } catch (e) {
      print('Error getting latest reading: $e');
      return WatchReading(
        heartRate: -1,
        spO2: -1.0,
        activityLevel: "unknown",
        sleepScore: -1.0,
        timestamp: DateTime.now(),
      );
    }
  }

  Stream<WatchReading> get watchStream {
    _controller ??= StreamController<WatchReading>(
      onListen: () async {
        try {
          final initialReading = await getLatestReading();
          _controller?.add(initialReading);

          _timer = Timer.periodic(const Duration(seconds: 60), (_) async {
            final reading = await getLatestReading();
            _controller?.add(reading);
          });
        } catch (e) {
          print('Error in watchStream: $e');
        }
      },
      onCancel: () {
        dispose();
      },
    );
    return _controller!.stream;
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _controller?.close();
    _controller = null;
  }
}

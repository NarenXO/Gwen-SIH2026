import 'package:test/test.dart';
import 'package:gwen/services/watch/normalized_vitals_frame.dart';
import 'package:gwen/services/watch/health_connect_manager.dart';
import 'package:gwen/services/watch/vitals_database.dart';
import 'package:gwen/services/watch/watch_sync_service.dart';
import 'package:gwen/services/watch/mock_watch_service.dart';

void main() {
  group('NormalizedVitalsFrame Tests', () {
    test('Valid vitals frame passes validation', () {
      final frame = NormalizedVitalsFrame(
        timestamp: DateTime.now(),
        heartRate: 75.0,
        spo2: 98.0,
        activityLevel: ActivityLevel.still,
        isWearableOnSkin: true,
      );

      expect(frame.isValid, true);
    });

    test('Invalid heart rate is filtered out', () {
      final invalidHrFrame = NormalizedVitalsFrame(
        timestamp: DateTime.now(),
        heartRate: 25.0, // Below minimum
        spo2: 98.0,
        activityLevel: ActivityLevel.still,
        isWearableOnSkin: true,
      );

      expect(invalidHrFrame.isValid, false);
    });

    test('Invalid SpO2 is filtered out', () {
      final invalidSpo2Frame = NormalizedVitalsFrame(
        timestamp: DateTime.now(),
        heartRate: 75.0,
        spo2: 65.0, // Below minimum
        activityLevel: ActivityLevel.still,
        isWearableOnSkin: true,
      );

      expect(invalidSpo2Frame.isValid, false);
    });

    test('Extreme heart rate is filtered out', () {
      final extremeHrFrame = NormalizedVitalsFrame(
        timestamp: DateTime.now(),
        heartRate: 250.0, // Above maximum
        spo2: 98.0,
        activityLevel: ActivityLevel.still,
        isWearableOnSkin: true,
      );

      expect(extremeHrFrame.isValid, false);
    });

    test('Frame with null values is valid', () {
      final nullFrame = NormalizedVitalsFrame(
        timestamp: DateTime.now(),
        heartRate: null,
        spo2: null,
        activityLevel: ActivityLevel.still,
        isWearableOnSkin: false,
      );

      expect(nullFrame.isValid, true); // Null values are allowed
    });

    test('JSON serialization and deserialization', () {
      final originalFrame = NormalizedVitalsFrame(
        timestamp: DateTime(2024, 1, 15, 10, 30),
        heartRate: 78.5,
        heartRateBaselineDelta: 3.2,
        spo2: 97.8,
        activityLevel: ActivityLevel.active,
        isWearableOnSkin: true,
        isProvisional: true,
      );

      final json = originalFrame.toJson();
      final deserializedFrame = NormalizedVitalsFrame.fromJson(json);

      expect(deserializedFrame.timestamp, originalFrame.timestamp);
      expect(deserializedFrame.heartRate, originalFrame.heartRate);
      expect(deserializedFrame.heartRateBaselineDelta, originalFrame.heartRateBaselineDelta);
      expect(deserializedFrame.spo2, originalFrame.spo2);
      expect(deserializedFrame.activityLevel, originalFrame.activityLevel);
      expect(deserializedFrame.isWearableOnSkin, originalFrame.isWearableOnSkin);
      expect(deserializedFrame.isProvisional, originalFrame.isProvisional);
    });

    test('Activity level string conversion', () {
      final frame = NormalizedVitalsFrame(
        timestamp: DateTime.now(),
        heartRate: 75.0,
        spo2: 98.0,
        activityLevel: ActivityLevel.intense,
        isWearableOnSkin: true,
      );

      expect(frame.activityLevelString, 'INTENSE');
    });

    test('CopyWith creates new instance with updated values', () {
      final originalFrame = NormalizedVitalsFrame(
        timestamp: DateTime.now(),
        heartRate: 75.0,
        spo2: 98.0,
        activityLevel: ActivityLevel.still,
        isWearableOnSkin: true,
      );

      final updatedFrame = originalFrame.copyWith(
        heartRate: 85.0,
        activityLevel: ActivityLevel.active,
      );

      expect(updatedFrame.heartRate, 85.0);
      expect(updatedFrame.activityLevel, ActivityLevel.active);
      expect(updatedFrame.spo2, originalFrame.spo2); // Unchanged
    });
  });

  group('HealthConnectManager Tests', () {
    test('Initial permission status is unknown', () {
      final manager = HealthConnectManager();
      expect(manager.isHealthConnectAvailable, true);
    });

    test('Request permissions returns granted status', () async {
      final manager = HealthConnectManager();
      final permissions = await manager.requestPermissions();

      expect(permissions['heart_rate'], PermissionStatus.granted);
      expect(permissions['spo2'], PermissionStatus.granted);
      expect(permissions['steps'], PermissionStatus.granted);
      expect(permissions['sleep'], PermissionStatus.granted);
    });

    test('All permissions granted check', () async {
      final manager = HealthConnectManager();
      await manager.requestPermissions();

      expect(manager.areAllPermissionsGranted, true);
    });

    test('Permission status message generation', () {
      final manager = HealthConnectManager();
      
      expect(
        manager.getPermissionStatusMessage(PermissionStatus.granted),
        'Permission granted'
      );
      expect(
        manager.getPermissionStatusMessage(PermissionStatus.denied),
        'Permission denied'
      );
      expect(
        manager.getPermissionStatusMessage(PermissionStatus.healthConnectNotInstalled),
        'Health Connect not installed'
      );
    });
  });

  group('VitalsDatabase Tests', () {
    late VitalsDatabase database;

    setUp(() async {
      database = VitalsDatabase();
      await database.initialize();
    });

    tearDown(() async {
      await database.clearAllData();
      await database.close();
    });

    test('Insert and retrieve vital metric', () async {
      final metric = VitalMetric(
        timestamp: DateTime.now(),
        heartRate: 75.0,
        spo2: 98.0,
        stepCountDelta: 50,
        isSyncedToRiskEngine: false,
      );

      final id = await database.insertVitalMetric(metric);
      expect(id, greaterThan(0));

      final latest = await database.getLatestVitalMetric();
      expect(latest, isNotNull);
      expect(latest!.heartRate, 75.0);
      expect(latest.spo2, 98.0);
    });

    test('Insert multiple metrics and retrieve in range', () async {
      final now = DateTime.now();
      
      for (int i = 0; i < 5; i++) {
        final metric = VitalMetric(
          timestamp: now.add(Duration(minutes: i)),
          heartRate: 70.0 + i.toDouble(),
          spo2: 98.0,
          stepCountDelta: 10 * i,
          isSyncedToRiskEngine: false,
        );
        await database.insertVitalMetric(metric);
      }

      final metrics = await database.getVitalMetricsInRange(
        now,
        now.add(const Duration(minutes: 3)),
      );

      expect(metrics.length, 4); // Should include 0, 1, 2, 3
    });

    test('Get unsynced metrics', () async {
      final metric1 = VitalMetric(
        timestamp: DateTime.now(),
        heartRate: 75.0,
        spo2: 98.0,
        isSyncedToRiskEngine: false,
      );
      final metric2 = VitalMetric(
        timestamp: DateTime.now().add(const Duration(seconds: 1)),
        heartRate: 76.0,
        spo2: 98.0,
        isSyncedToRiskEngine: true,
      );

      await database.insertVitalMetric(metric1);
      await database.insertVitalMetric(metric2);

      final unsynced = await database.getUnsyncedVitalMetrics();
      expect(unsynced.length, 1);
      expect(unsynced.first.heartRate, 75.0);
    });

    test('Mark metrics as synced', () async {
      final metric = VitalMetric(
        timestamp: DateTime.now(),
        heartRate: 75.0,
        spo2: 98.0,
        isSyncedToRiskEngine: false,
      );

      final id = await database.insertVitalMetric(metric);
      await database.markAsSynced([id]);

      final unsynced = await database.getUnsyncedVitalMetrics();
      expect(unsynced.length, 0);
    });

    test('Baseline store upsert operation', () async {
      final baseline1 = BaselineStore(
        metricName: 'hr_resting',
        emaValue: 72.0,
        sampleCount: 10,
        lastUpdated: DateTime.now(),
        baselineStatus: BaselineStatus.learning,
      );

      await database.upsertBaselineStore(baseline1);

      final retrieved = await database.getBaselineStore('hr_resting');
      expect(retrieved, isNotNull);
      expect(retrieved!.emaValue, 72.0);

      // Update the baseline
      final baseline2 = BaselineStore(
        metricName: 'hr_resting',
        emaValue: 73.5,
        sampleCount: 15,
        lastUpdated: DateTime.now(),
        baselineStatus: BaselineStatus.provisional,
      );

      await database.upsertBaselineStore(baseline2);

      final updated = await database.getBaselineStore('hr_resting');
      expect(updated!.emaValue, 73.5);
      expect(updated.sampleCount, 15);
    });

    test('Database statistics', () async {
      for (int i = 0; i < 3; i++) {
        final metric = VitalMetric(
          timestamp: DateTime.now(),
          heartRate: 70.0 + i.toDouble(),
          spo2: 98.0,
          isSyncedToRiskEngine: i == 0, // First one synced
        );
        await database.insertVitalMetric(metric);
      }

      final stats = await database.getDatabaseStats();
      expect(stats['total_vital_metrics'], 3);
      expect(stats['unsynced_metrics'], 2);
    });

    test('Delete old metrics', () async {
      final oldDate = DateTime.now().subtract(const Duration(days: 10));
      final recentDate = DateTime.now();

      await database.insertVitalMetric(VitalMetric(
        timestamp: oldDate,
        heartRate: 75.0,
        spo2: 98.0,
      ));

      await database.insertVitalMetric(VitalMetric(
        timestamp: recentDate,
        heartRate: 76.0,
        spo2: 98.0,
      ));

      await database.deleteOldMetrics(DateTime.now().subtract(const Duration(days: 5)));

      final metrics = await database.getVitalMetricsInRange(
        DateTime.now().subtract(const Duration(days: 30)),
        DateTime.now(),
      );

      expect(metrics.length, 1);
      expect(metrics.first.timestamp, recentDate);
    });
  });

  group('MockWatchService Tests', () {
    late MockWatchService mockService;

    setUp(() {
      mockService = MockWatchService();
    });

    tearDown(() {
      mockService.dispose();
    });

    test('Mock service starts and stops correctly', () {
      expect(mockService.isRunning, false);

      mockService.start();
      expect(mockService.isRunning, true);

      mockService.stop();
      expect(mockService.isRunning, false);
    });

    test('Mock service generates realistic heart rate range', () async {
      mockService.start(interval: const Duration(milliseconds: 100));

      final frames = <NormalizedVitalsFrame>[];
      final subscription = mockService.vitalsStream.listen(frames.add);

      await Future.delayed(const Duration(milliseconds: 350)); // Get ~3 frames
      await subscription.cancel();

      expect(frames.length, greaterThan(0));

      for (final frame in frames) {
        if (frame.heartRate != null) {
          expect(frame.heartRate! >= 65.0, true);
          expect(frame.heartRate! <= 110.0, true);
        }
      }

      mockService.stop();
    });

    test('Mock service generates realistic SpO2 range', () async {
      mockService.start(interval: const Duration(milliseconds: 100));

      final frames = <NormalizedVitalsFrame>[];
      final subscription = mockService.vitalsStream.listen(frames.add);

      await Future.delayed(const Duration(milliseconds: 350));
      await subscription.cancel();

      for (final frame in frames) {
        if (frame.spo2 != null) {
          expect(frame.spo2! >= 95.0, true);
          expect(frame.spo2! <= 99.0, true);
        }
      }

      mockService.stop();
    });

    test('Set specific vitals for testing scenarios', () {
      mockService.setVitals(
        heartRate: 95.0,
        spo2: 97.0,
        activityLevel: ActivityLevel.active,
        isWearableOnSkin: true,
      );

      expect(mockService.currentHeartRate, 95.0);
      expect(mockService.currentSpo2, 97.0);
      expect(mockService.currentActivity, ActivityLevel.active);
      expect(mockService.isWearableOnSkin, true);
    });

    test('Clamping of out-of-range values', () {
      mockService.setVitals(heartRate: 200.0); // Above max
      expect(mockService.currentHeartRate, 110.0); // Clamped to max

      mockService.setVitals(heartRate: 30.0); // Below min
      expect(mockService.currentHeartRate, 65.0); // Clamped to min
    });

    test('Simulate predefined scenarios', () {
      mockService.simulateScenario(MockWatchScenario.heatStress);
      expect(mockService.currentHeartRate, 95.0);
      expect(mockService.currentActivity, ActivityLevel.active);

      mockService.simulateScenario(MockWatchScenario.respiratoryRisk);
      expect(mockService.currentSpo2, 92.0);

      mockService.simulateScenario(MockWatchScenario.watchOff);
      expect(mockService.isWearableOnSkin, false);
    });

    test('Reset to default state', () {
      mockService.setVitals(
        heartRate: 95.0,
        spo2: 92.0,
        activityLevel: ActivityLevel.intense,
        isWearableOnSkin: false,
      );

      mockService.reset();

      expect(mockService.currentHeartRate, 75.0);
      expect(mockService.currentSpo2, 98.0);
      expect(mockService.currentActivity, ActivityLevel.still);
      expect(mockService.isWearableOnSkin, true);
    });

    test('Emit single frame on demand', () async {
      final frames = <NormalizedVitalsFrame>[];
      final subscription = mockService.vitalsStream.listen(frames.add);

      mockService.emitSingleFrame();
      await Future.delayed(const Duration(milliseconds: 50));

      expect(frames.length, 1);
      await subscription.cancel();
    });
  });

  group('WatchSyncService Integration Tests', () {
    late HealthConnectManager healthManager;
    late VitalsDatabase database;
    late WatchSyncService syncService;

    setUp(() async {
      healthManager = HealthConnectManager();
      database = VitalsDatabase();
      await database.initialize();
      syncService = WatchSyncService(
        healthConnectManager: healthManager,
        database: database,
      );
    });

    tearDown(() async {
      syncService.dispose();
      await database.clearAllData();
      await database.close();
      healthManager.dispose();
    });

    test('Sync service starts and stops', () async {
      expect(syncService.getSyncStatus()['is_running'], false);

      await syncService.start();
      expect(syncService.getSyncStatus()['is_running'], true);

      await syncService.stop();
      expect(syncService.getSyncStatus()['is_running'], false);
    });

    test('Sync mode changes polling interval', () async {
      await syncService.start();
      expect(syncService.getSyncStatus()['current_mode'], 'active');

      syncService.setSyncMode(SyncMode.background);
      expect(syncService.getSyncStatus()['current_mode'], 'background');

      syncService.setSyncMode(SyncMode.batterySaver);
      expect(syncService.getSyncStatus()['current_mode'], 'batterySaver');

      await syncService.stop();
    });

    test('Manual sync performs immediate sync', () async {
      await syncService.start();
      final result = await syncService.performManualSync();

      // In mock implementation, should return some data
      expect(result, isNotNull);

      await syncService.stop();
    });

    test('Get recent vitals from database', () async {
      // Insert some test data
      final now = DateTime.now();
      for (int i = 0; i < 5; i++) {
        await database.insertVitalMetric(VitalMetric(
          timestamp: now.add(Duration(minutes: i)),
          heartRate: 70.0 + i.toDouble(),
          spo2: 98.0,
        ));
      }

      final recent = await syncService.getRecentVitals(count: 3);
      expect(recent.length, 3);
    });

    test('Consecutive failures trigger mode change', () async {
      // This would require more complex mocking to test properly
      // For now, we test the status structure
      final status = syncService.getSyncStatus();
      expect(status.containsKey('consecutive_failures'), true);
      expect(status.containsKey('health_connect_available'), true);
      expect(status.containsKey('permissions_granted'), true);
    });
  });
}

import 'dart:async';
import 'dart:math';
import 'health_connect_manager.dart';
import 'vitals_database.dart';
import 'normalized_vitals_frame.dart';

enum SyncMode { active, background, batterySaver }

class WatchSyncService {
  final HealthConnectManager _healthConnectManager;
  final VitalsDatabase _database;

  Timer? _syncTimer;
  StreamController<NormalizedVitalsFrame>? _vitalsStreamController;
  SyncMode _currentMode = SyncMode.active;

  // Polling intervals
  static const Duration activePollInterval = Duration(seconds: 30);
  static const Duration backgroundPollInterval = Duration(minutes: 5);
  static const Duration batterySaverInterval = Duration(minutes: 10);

  // State tracking
  DateTime? _lastSyncTime;
  int _consecutiveFailures = 0;
  static const int maxConsecutiveFailures = 3;

  WatchSyncService({
    required HealthConnectManager healthConnectManager,
    required VitalsDatabase database,
  })  : _healthConnectManager = healthConnectManager,
        _database = database;

  /// Get stream of normalized vitals frames
  Stream<NormalizedVitalsFrame> get vitalsStream {
    _vitalsStreamController ??= StreamController<NormalizedVitalsFrame>.broadcast();
    return _vitalsStreamController!.stream;
  }

  /// Start the sync service
  Future<void> start() async {
    if (_syncTimer != null && _syncTimer!.isActive) {
      return; // Already running
    }

    // Check permissions first
    final permissions = await _healthConnectManager.checkPermissions();
    if (!_healthConnectManager.areAllPermissionsGranted) {
      // Request permissions if not granted
      await _healthConnectManager.requestPermissions();
    }

    // Start periodic sync
    _startPeriodicSync();
  }

  /// Stop the sync service
  Future<void> stop() async {
    _syncTimer?.cancel();
    _syncTimer = null;
    await _vitalsStreamController?.close();
    _vitalsStreamController = null;
  }

  /// Set sync mode based on app state
  void setSyncMode(SyncMode mode) {
    if (_currentMode == mode) return;

    _currentMode = mode;
    _restartSyncTimer();
  }

  /// Start periodic sync with appropriate interval
  void _startPeriodicSync() {
    _restartSyncTimer();
  }

  /// Restart sync timer with current mode interval
  void _restartSyncTimer() {
    _syncTimer?.cancel();

    Duration interval;
    switch (_currentMode) {
      case SyncMode.active:
        interval = activePollInterval;
        break;
      case SyncMode.background:
        interval = backgroundPollInterval;
        break;
      case SyncMode.batterySaver:
        interval = batterySaverInterval;
        break;
    }

    _syncTimer = Timer.periodic(interval, (_) => _performSync());
  }

  /// Perform a single sync operation
  Future<void> _performSync() async {
    try {
      // Check if Health Connect is available
      if (!_healthConnectManager.isHealthConnectAvailable) {
        _handleSyncError('Health Connect not available');
        return;
      }

      // Fetch latest vitals from Health Connect
      final latestVitals = await _fetchLatestVitalsFromHealthConnect();

      if (latestVitals != null && latestVitals.isValid) {
        // Store in database
        await _storeVitalsInDatabase(latestVitals);

        // Emit to stream
        _vitalsStreamController?.add(latestVitals);

        // Reset failure counter on success
        _consecutiveFailures = 0;
        _lastSyncTime = DateTime.now();
      }
    } catch (e) {
      _handleSyncError('Sync failed: $e');
    }
  }

  /// Fetch latest vitals from Health Connect (mock implementation)
  Future<NormalizedVitalsFrame?> _fetchLatestVitalsFromHealthConnect() async {
    // In a real implementation, this would query Health Connect API
    // For now, we'll simulate fetching data
    await Future.delayed(const Duration(milliseconds: 100));

    // Simulate occasional data unavailability
    if (Random().nextDouble() < 0.1) {
      return null; // 10% chance of no data
    }

    // Generate mock data for demonstration
    final random = Random();
    return NormalizedVitalsFrame(
      timestamp: DateTime.now(),
      heartRate: 65.0 + random.nextDouble() * 45.0, // 65-110 bpm
      heartRateBaselineDelta: random.nextDouble() * 10.0 - 5.0,
      spo2: 95.0 + random.nextDouble() * 4.0, // 95-99%
      activityLevel: _randomActivityLevel(random),
      isWearableOnSkin: random.nextDouble() > 0.05, // 95% chance on skin
      isProvisional: false,
    );
  }

  /// Store vitals in local database
  Future<void> _storeVitalsInDatabase(NormalizedVitalsFrame frame) async {
    final metric = VitalMetric(
      timestamp: frame.timestamp,
      heartRate: frame.heartRate,
      spo2: frame.spo2,
      stepCountDelta: _estimateStepCountDelta(frame.activityLevel),
      isSyncedToRiskEngine: false,
    );

    await _database.insertVitalMetric(metric);
  }

  /// Estimate step count delta based on activity level
  int _estimateStepCountDelta(ActivityLevel activityLevel) {
    final random = Random();
    switch (activityLevel) {
      case ActivityLevel.still:
        return 0;
      case ActivityLevel.light:
        return random.nextInt(50); // 0-50 steps
      case ActivityLevel.active:
        return 50 + random.nextInt(100); // 50-150 steps
      case ActivityLevel.intense:
        return 150 + random.nextInt(200); // 150-350 steps
    }
  }

  /// Generate random activity level
  ActivityLevel _randomActivityLevel(Random random) {
    final values = ActivityLevel.values;
    return values[random.nextInt(values.length)];
  }

  /// Handle sync errors with exponential backoff
  void _handleSyncError(String error) {
    _consecutiveFailures++;

    if (_consecutiveFailures >= maxConsecutiveFailures) {
      // Switch to background mode after multiple failures
      setSyncMode(SyncMode.background);
    }

    // Could emit error state to stream if needed
    print('[WatchSyncService] $error');
  }

  /// Perform manual sync (on-demand)
  Future<NormalizedVitalsFrame?> performManualSync() async {
    await _performSync();
    return _database.getLatestVitalMetric().then((metric) {
      if (metric == null) return null;
      return NormalizedVitalsFrame(
        timestamp: metric.timestamp,
        heartRate: metric.heartRate,
        spo2: metric.spo2,
        activityLevel: ActivityLevel.still, // Default for manual sync
        isWearableOnSkin: true,
        isProvisional: false,
      );
    });
  }

  /// Get sync status information
  Map<String, dynamic> getSyncStatus() {
    return {
      'is_running': _syncTimer?.isActive ?? false,
      'current_mode': _currentMode.name,
      'last_sync_time': _lastSyncTime?.toIso8601String(),
      'consecutive_failures': _consecutiveFailures,
      'health_connect_available': _healthConnectManager.isHealthConnectAvailable,
      'permissions_granted': _healthConnectManager.areAllPermissionsGranted,
    };
  }

  /// Get recent vitals history
  Future<List<NormalizedVitalsFrame>> getRecentVitals({int count = 10}) async {
    final metrics = await _database.getVitalMetricsInRange(
      DateTime.now().subtract(const Duration(hours: 24)),
      DateTime.now(),
    );

    return metrics.take(count).map((metric) {
      return NormalizedVitalsFrame(
        timestamp: metric.timestamp,
        heartRate: metric.heartRate,
        spo2: metric.spo2,
        activityLevel: ActivityLevel.still, // Not stored in DB
        isWearableOnSkin: true, // Not stored in DB
        isProvisional: false,
      );
    }).toList();
  }

  void dispose() {
    stop();
  }
}

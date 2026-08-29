import 'dart:async';
import 'dart:math';
import 'normalized_vitals_frame.dart';

class MockWatchService {
  Timer? _simulationTimer;
  final StreamController<NormalizedVitalsFrame> _vitalsController =
      StreamController<NormalizedVitalsFrame>.broadcast();
  final Random _random = Random();

  // Mock watch state
  double _currentHeartRate = 75.0;
  double _currentSpo2 = 98.0;
  ActivityLevel _currentActivity = ActivityLevel.still;
  bool _isWearableOnSkin = true;
  bool _isRunning = false;

  // Realistic ranges for simulation
  static const double minHeartRate = 65.0;
  static const double maxHeartRate = 110.0;
  static const double minSpo2 = 95.0;
  static const double maxSpo2 = 99.0;

  // Drift parameters for realistic simulation
  static const double heartRateDrift = 2.0; // Max change per reading
  static const double spo2Drift = 0.5; // Max change per reading

  /// Get stream of mock vitals
  Stream<NormalizedVitalsFrame> get vitalsStream => _vitalsController.stream;

  /// Get current mock state
  double get currentHeartRate => _currentHeartRate;
  double get currentSpo2 => _currentSpo2;
  ActivityLevel get currentActivity => _currentActivity;
  bool get isWearableOnSkin => _isWearableOnSkin;
  bool get isRunning => _isRunning;

  /// Start the mock watch simulation
  void start({Duration interval = const Duration(seconds: 2)}) {
    if (_isRunning) return;

    _isRunning = true;
    _simulationTimer = Timer.periodic(interval, (_) => _emitMockVitals());
  }

  /// Stop the mock watch simulation
  void stop() {
    _simulationTimer?.cancel();
    _simulationTimer = null;
    _isRunning = false;
  }

  /// Emit mock vitals frame with realistic drift
  void _emitMockVitals() {
    // Apply realistic drift to heart rate
    _currentHeartRate += (_random.nextDouble() * heartRateDrift * 2) - heartRateDrift;
    _currentHeartRate = _clampValue(_currentHeartRate, minHeartRate, maxHeartRate);

    // Apply realistic drift to SpO2
    _currentSpo2 += (_random.nextDouble() * spo2Drift * 2) - spo2Drift;
    _currentSpo2 = _clampValue(_currentSpo2, minSpo2, maxSpo2);

    // Occasionally change activity level
    if (_random.nextDouble() < 0.1) {
      _currentActivity = _randomActivityLevel();
    }

    // Occasionally simulate watch taken off
    if (_random.nextDouble() < 0.02) {
      _isWearableOnSkin = !_isWearableOnSkin;
    }

    // Generate the vitals frame
    final frame = NormalizedVitalsFrame(
      timestamp: DateTime.now(),
      heartRate: _isWearableOnSkin ? _currentHeartRate : null,
      spo2: _isWearableOnSkin ? _currentSpo2 : null,
      activityLevel: _currentActivity,
      isWearableOnSkin: _isWearableOnSkin,
      isProvisional: false,
    );

    _vitalsController.add(frame);
  }

  /// Manually set specific vitals for testing scenarios
  void setVitals({
    double? heartRate,
    double? spo2,
    ActivityLevel? activityLevel,
    bool? isWearableOnSkin,
  }) {
    if (heartRate != null) {
      _currentHeartRate = _clampValue(heartRate, minHeartRate, maxHeartRate);
    }
    if (spo2 != null) {
      _currentSpo2 = _clampValue(spo2, minSpo2, maxSpo2);
    }
    if (activityLevel != null) {
      _currentActivity = activityLevel;
    }
    if (isWearableOnSkin != null) {
      _isWearableOnSkin = isWearableOnSkin;
    }
  }

  /// Simulate specific test scenarios
  void simulateScenario(MockWatchScenario scenario) {
    switch (scenario) {
      case MockWatchScenario.normal:
        setVitals(
          heartRate: 75.0,
          spo2: 98.0,
          activityLevel: ActivityLevel.still,
          isWearableOnSkin: true,
        );
        break;
      case MockWatchScenario.heatStress:
        setVitals(
          heartRate: 95.0,
          spo2: 97.0,
          activityLevel: ActivityLevel.active,
          isWearableOnSkin: true,
        );
        break;
      case MockWatchScenario.respiratoryRisk:
        setVitals(
          heartRate: 85.0,
          spo2: 92.0,
          activityLevel: ActivityLevel.still,
          isWearableOnSkin: true,
        );
        break;
      case MockWatchScenario.cardioStrain:
        setVitals(
          heartRate: 105.0,
          spo2: 98.0,
          activityLevel: ActivityLevel.light,
          isWearableOnSkin: true,
        );
        break;
      case MockWatchScenario.fatigue:
        setVitals(
          heartRate: 95.0,
          spo2: 97.0,
          activityLevel: ActivityLevel.intense,
          isWearableOnSkin: true,
        );
        break;
      case MockWatchScenario.watchOff:
        setVitals(
          isWearableOnSkin: false,
        );
        break;
    }
  }

  /// Get random activity level
  ActivityLevel _randomActivityLevel() {
    final values = ActivityLevel.values;
    return values[_random.nextInt(values.length)];
  }

  /// Helper method to clamp values between min and max
  double _clampValue(double value, double min, double max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  /// Reset to default state
  void reset() {
    _currentHeartRate = 75.0;
    _currentSpo2 = 98.0;
    _currentActivity = ActivityLevel.still;
    _isWearableOnSkin = true;
  }

  /// Emit a single frame immediately (useful for testing)
  void emitSingleFrame() {
    _emitMockVitals();
  }

  void dispose() {
    stop();
    _vitalsController.close();
  }
}

/// Predefined test scenarios for mock watch
enum MockWatchScenario {
  normal,
  heatStress,
  respiratoryRisk,
  cardioStrain,
  fatigue,
  watchOff,
}

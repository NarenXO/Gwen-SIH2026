import 'dart:async';
import 'dart:math';
import '../../backend/risk_engine/risk_models.dart';

/// IMU sensor reading data
class ImuReading {
  final double accelerationX;
  final double accelerationY;
  final double accelerationZ;
  final DateTime timestamp;

  ImuReading({
    required this.accelerationX,
    required this.accelerationY,
    required this.accelerationZ,
    required this.timestamp,
  });

  /// Calculate vector magnitude (total acceleration)
  double get magnitude => sqrt(
        accelerationX * accelerationX +
        accelerationY * accelerationY +
        accelerationZ * accelerationZ,
      );

  /// Convert to G-force (assuming 9.81 m/s² = 1g)
  double get gForce => magnitude / 9.81;
}

/// Fall detection event
class FallEvent {
  final DateTime detectedAt;
  final double impactForce;
  final double heartRateBefore;
  final double heartRateAfter;
  final double heartRateChangePercent;
  final Duration stillnessDuration;
  final bool isConfirmed;

  FallEvent({
    required this.detectedAt,
    required this.impactForce,
    required this.heartRateBefore,
    required this.heartRateAfter,
    required this.heartRateChangePercent,
    required this.stillnessDuration,
    required this.isConfirmed,
  });

  Map<String, dynamic> toJson() => {
        'detected_at': detectedAt.toIso8601String(),
        'impact_force': impactForce,
        'heart_rate_before': heartRateBefore,
        'heart_rate_after': heartRateAfter,
        'heart_rate_change_percent': heartRateChangePercent,
        'stillness_duration_ms': stillnessDuration.inMilliseconds,
        'is_confirmed': isConfirmed,
      };

  factory FallEvent.fromJson(Map<String, dynamic> json) => FallEvent(
        detectedAt: DateTime.parse(json['detected_at'] as String),
        impactForce: json['impact_force'] as double,
        heartRateBefore: json['heart_rate_before'] as double,
        heartRateAfter: json['heart_rate_after'] as double,
        heartRateChangePercent: json['heart_rate_change_percent'] as double,
        stillnessDuration: Duration(
          milliseconds: json['stillness_duration_ms'] as int,
        ),
        isConfirmed: json['is_confirmed'] as bool,
      );
}

/// Fall detection configuration
class FallDetectionConfig {
  final double impactThreshold; // G-force threshold for impact detection
  final double stillnessThreshold; // G-force threshold for stillness detection
  final Duration stillnessDuration; // Minimum stillness duration
  final double heartRateChangeThreshold; // Percentage change threshold
  final Duration heartRateMonitoringWindow; // Time window to check HR change
  final Duration confirmationTimeout; // Time to wait for user confirmation

  const FallDetectionConfig({
    this.impactThreshold = 3.0, // 3.0g impact
    this.stillnessThreshold = 0.2, // 0.2g motion delta
    this.stillnessDuration = const Duration(seconds: 3), // 3 seconds stillness
    this.heartRateChangeThreshold = 15.0, // 15% HR change
    this.heartRateMonitoringWindow = const Duration(seconds: 10), // 10 seconds window
    this.confirmationTimeout = const Duration(seconds: 10), // 10 seconds confirmation
  });
}

/// Fall detection service with safety guardrails
class FallDetectionService {
  final FallDetectionConfig _config;
  final StreamController<FallEvent> _fallEventController = StreamController<FallEvent>.broadcast();

  // State tracking
  final List<ImuReading> _recentImuReadings = [];
  double? _baselineHeartRate;
  double? _preImpactHeartRate;
  DateTime? _impactTimestamp;
  DateTime? _stillnessStartTime;
  bool _isMonitoringStillness = false;
  Timer? _confirmationTimer;
  Timer? _stillnessTimer;

  FallDetectionConfig get config => _config;

  FallDetectionService({FallDetectionConfig? config})
      : _config = config ?? const FallDetectionConfig();

  /// Stream of fall detection events
  Stream<FallEvent> get fallEventStream => _fallEventController.stream;

  /// Process IMU reading
  void processImuReading(ImuReading reading) {
    _recentImuReadings.add(reading);
    
    // Keep only recent readings (last 30 seconds)
    final cutoffTime = DateTime.now().subtract(const Duration(seconds: 30));
    _recentImuReadings.removeWhere((r) => r.timestamp.isBefore(cutoffTime));

    // Check for impact
    _checkForImpact(reading);
  }

  /// Update heart rate baseline
  void updateHeartRate(double heartRate) {
    _baselineHeartRate = heartRate;
    if (!_isMonitoringStillness) {
      _preImpactHeartRate = heartRate;
    }
  }

  /// Check for impact spike
  void _checkForImpact(ImuReading reading) {
    final gForce = reading.gForce;

    if (gForce >= _config.impactThreshold) {
      // Impact detected - start monitoring for stillness
      _startStillnessMonitoring(reading);
    }
  }

  /// Start monitoring for sustained stillness after impact
  void _startStillnessMonitoring(ImuReading impactReading) {
    _impactTimestamp = impactReading.timestamp;
    _preImpactHeartRate = _baselineHeartRate;
    _isMonitoringStillness = true;
    _stillnessStartTime = DateTime.now();

    // Cancel existing stillness timer if any
    _stillnessTimer?.cancel();

    // Start timer to check for sustained stillness
    _stillnessTimer = Timer(_config.stillnessDuration, () {
      _checkStillnessConfirmation();
    });
  }

  /// Check if stillness was sustained
  void _checkStillnessConfirmation() {
    if (!_isMonitoringStillness) return;

    final now = DateTime.now();
    final stillnessEnd = _stillnessStartTime!.add(_config.stillnessDuration);
    
    // Check if motion remained below threshold for required duration
    final readingsInWindow = _recentImuReadings.where((r) =>
      r.timestamp.isAfter(_stillnessStartTime!) && 
      r.timestamp.isBefore(stillnessEnd)
    ).toList();

    if (readingsInWindow.isEmpty) {
      _resetMonitoring();
      return;
    }

    // Calculate average motion during stillness window
    final avgMotion = readingsInWindow
        .map((r) => r.gForce)
        .reduce((a, b) => a + b) / readingsInWindow.length;

    if (avgMotion <= _config.stillnessThreshold) {
      // Stillness confirmed - check heart rate change
      _checkHeartRateChange();
    } else {
      // Motion too high - false alarm
      _resetMonitoring();
    }
  }

  /// Check for significant heart rate change
  void _checkHeartRateChange() {
    if (_preImpactHeartRate == null || _baselineHeartRate == null) {
      // Insufficient HR data - still trigger as precaution
      _triggerFallConfirmation(heartRateChangePercent: 0.0);
      return;
    }

    final currentHeartRate = _baselineHeartRate!;
    final previousHeartRate = _preImpactHeartRate!;
    
    // Calculate percentage change
    final changePercent = ((currentHeartRate - previousHeartRate) / previousHeartRate).abs() * 100;

    if (changePercent >= _config.heartRateChangeThreshold) {
      // Significant HR change detected - confirm fall
      _triggerFallConfirmation(
        heartRateChangePercent: changePercent,
        heartRateBefore: previousHeartRate,
        heartRateAfter: currentHeartRate,
      );
    } else {
      // No significant HR change - could be normal activity
      // Still trigger confirmation as precaution but mark as less certain
      _triggerFallConfirmation(
        heartRateChangePercent: changePercent,
        heartRateBefore: previousHeartRate,
        heartRateAfter: currentHeartRate,
        isConfirmed: false,
      );
    }
  }

  /// Trigger fall confirmation event
  void _triggerFallConfirmation({
    double heartRateChangePercent = 0.0,
    double heartRateBefore = 0.0,
    double heartRateAfter = 0.0,
    bool isConfirmed = true,
  }) {
    final impactReading = _recentImuReadings.lastWhere(
      (r) => r.timestamp == _impactTimestamp,
      orElse: () => ImuReading(
        accelerationX: 0,
        accelerationY: 0,
        accelerationZ: 0,
        timestamp: DateTime.now(),
      ),
    );

    final stillnessDuration = _stillnessStartTime != null
        ? DateTime.now().difference(_stillnessStartTime!)
        : Duration.zero;

    final event = FallEvent(
      detectedAt: _impactTimestamp ?? DateTime.now(),
      impactForce: impactReading.gForce,
      heartRateBefore: heartRateBefore,
      heartRateAfter: heartRateAfter,
      heartRateChangePercent: heartRateChangePercent,
      stillnessDuration: stillnessDuration,
      isConfirmed: isConfirmed,
    );

    _fallEventController.add(event);

    // Start confirmation timer for user response
    _startConfirmationTimer(event);
  }

  /// Start confirmation timer for user to cancel
  void _startConfirmationTimer(FallEvent event) {
    _confirmationTimer?.cancel();
    _confirmationTimer = Timer(_config.confirmationTimeout, () {
      // Auto-confirm if no user response
      if (!event.isConfirmed) {
        // Re-trigger as confirmed fall
        _triggerFallConfirmation(
          heartRateChangePercent: event.heartRateChangePercent,
          heartRateBefore: event.heartRateBefore,
          heartRateAfter: event.heartRateAfter,
          isConfirmed: true,
        );
      }
    });
  }

  /// Cancel fall confirmation (user responded they're okay)
  void cancelFallConfirmation() {
    _confirmationTimer?.cancel();
    _resetMonitoring();
  }

  /// Reset monitoring state
  void _resetMonitoring() {
    _isMonitoringStillness = false;
    _impactTimestamp = null;
    _stillnessStartTime = null;
    _stillnessTimer?.cancel();
    _confirmationTimer?.cancel();
  }

  /// Manual fall trigger for testing
  void triggerManualFall() {
    _triggerFallConfirmation(
      heartRateChangePercent: 20.0, // Simulate significant HR change
      heartRateBefore: 70.0,
      heartRateAfter: 84.0,
      isConfirmed: true,
    );
  }

  /// Get current monitoring state
  bool get isMonitoringStillness => _isMonitoringStillness;

  /// Get time since impact (if monitoring)
  Duration? get timeSinceImpact {
    if (_impactTimestamp == null) return null;
    return DateTime.now().difference(_impactTimestamp!);
  }

  /// Clear recent readings (for testing)
  void clearReadings() {
    _recentImuReadings.clear();
    _resetMonitoring();
  }

  /// Dispose resources
  void dispose() {
    _fallEventController.close();
    _stillnessTimer?.cancel();
    _confirmationTimer?.cancel();
  }
}

/// Mock IMU sensor for testing
class MockImuSensor {
  final double _baseAcceleration;
  final Random _random;

  MockImuSensor({double baseAcceleration = 9.81})
      : _baseAcceleration = baseAcceleration,
        _random = Random();

  /// Generate normal activity reading
  ImuReading generateNormalReading() {
    return ImuReading(
      accelerationX: _baseAcceleration + _random.nextDouble() * 0.5 - 0.25,
      accelerationY: _baseAcceleration + _random.nextDouble() * 0.5 - 0.25,
      accelerationZ: _baseAcceleration + _random.nextDouble() * 0.5 - 0.25,
      timestamp: DateTime.now(),
    );
  }

  /// Generate impact reading (fall simulation)
  ImuReading generateImpactReading({double impactForce = 3.5}) {
    return ImuReading(
      accelerationX: _baseAcceleration * impactForce,
      accelerationY: _baseAcceleration * impactForce * 0.8,
      accelerationZ: _baseAcceleration * impactForce * 0.6,
      timestamp: DateTime.now(),
    );
  }

  /// Generate stillness reading (post-fall)
  ImuReading generateStillnessReading() {
    return ImuReading(
      accelerationX: _baseAcceleration + _random.nextDouble() * 0.1 - 0.05,
      accelerationY: _baseAcceleration + _random.nextDouble() * 0.1 - 0.05,
      accelerationZ: _baseAcceleration + _random.nextDouble() * 0.1 - 0.05,
      timestamp: DateTime.now(),
    );
  }

  /// Generate running/jumping reading (false alarm scenario)
  ImuReading generateActivityReading() {
    return ImuReading(
      accelerationX: _baseAcceleration * 1.5 + _random.nextDouble(),
      accelerationY: _baseAcceleration * 1.2 + _random.nextDouble(),
      accelerationZ: _baseAcceleration * 1.8 + _random.nextDouble(),
      timestamp: DateTime.now(),
    );
  }
}

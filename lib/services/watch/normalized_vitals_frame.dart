import 'dart:convert';

enum ActivityLevel { still, light, active, intense }

class NormalizedVitalsFrame {
  final DateTime timestamp;
  final double? heartRate; // Beats per minute
  final double? heartRateBaselineDelta; // Difference from personal baseline
  final double? spo2; // Percentage
  final ActivityLevel activityLevel;
  final bool isWearableOnSkin; // True if valid PPG contact detected
  final bool isProvisional; // True if data is provisional during baseline learning

  NormalizedVitalsFrame({
    required this.timestamp,
    this.heartRate,
    this.heartRateBaselineDelta,
    this.spo2,
    required this.activityLevel,
    this.isWearableOnSkin = true,
    this.isProvisional = false,
  });

  factory NormalizedVitalsFrame.fromJson(Map<String, dynamic> json) {
    return NormalizedVitalsFrame(
      timestamp: DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
      heartRate: (json['heart_rate'] as num?)?.toDouble(),
      heartRateBaselineDelta: (json['heart_rate_baseline_delta'] as num?)?.toDouble(),
      spo2: (json['spo2'] as num?)?.toDouble(),
      activityLevel: _parseActivityLevel(json['activity_level']),
      isWearableOnSkin: json['is_wearable_on_skin'] as bool? ?? true,
      isProvisional: json['is_provisional'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'heart_rate': heartRate,
        'heart_rate_baseline_delta': heartRateBaselineDelta,
        'spo2': spo2,
        'activity_level': activityLevel.name,
        'is_wearable_on_skin': isWearableOnSkin,
        'is_provisional': isProvisional,
      };

  static ActivityLevel _parseActivityLevel(String? value) {
    switch (value?.toLowerCase()) {
      case 'still':
        return ActivityLevel.still;
      case 'light':
        return ActivityLevel.light;
      case 'active':
        return ActivityLevel.active;
      case 'intense':
        return ActivityLevel.intense;
      default:
        return ActivityLevel.still;
    }
  }

  String get activityLevelString => activityLevel.name.toUpperCase();

  bool get isValid {
    // Filter out noisy readings
    if (heartRate != null && (heartRate! < 30 || heartRate! > 220)) return false;
    if (spo2 != null && (spo2! < 70 || spo2! > 100)) return false;
    return true;
  }

  NormalizedVitalsFrame copyWith({
    DateTime? timestamp,
    double? heartRate,
    double? heartRateBaselineDelta,
    double? spo2,
    ActivityLevel? activityLevel,
    bool? isWearableOnSkin,
    bool? isProvisional,
  }) {
    return NormalizedVitalsFrame(
      timestamp: timestamp ?? this.timestamp,
      heartRate: heartRate ?? this.heartRate,
      heartRateBaselineDelta: heartRateBaselineDelta ?? this.heartRateBaselineDelta,
      spo2: spo2 ?? this.spo2,
      activityLevel: activityLevel ?? this.activityLevel,
      isWearableOnSkin: isWearableOnSkin ?? this.isWearableOnSkin,
      isProvisional: isProvisional ?? this.isProvisional,
    );
  }

  @override
  String toString() => jsonEncode(toJson());
}

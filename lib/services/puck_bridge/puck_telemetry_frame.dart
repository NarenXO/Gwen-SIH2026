import 'dart:convert';

enum PuckConnectionState { disconnected, connecting, connected, discovering }

class PuckTelemetryFrame {
  final DateTime timestamp;
  final double ambientTemp; // Celsius
  final double ambientHumidity; // Percentage
  final int gasTrendRaw; // VOC relative value
  final double baroPressure; // hPa
  final int? spotHr; // Optional manual check (bpm)
  final int? spotSpo2; // Optional manual check (%)
  final int batteryLevel; // 0 - 100 %
  final bool isCharging; // Solar / USB charging status

  PuckTelemetryFrame({
    required this.timestamp,
    required this.ambientTemp,
    required this.ambientHumidity,
    required this.gasTrendRaw,
    required this.baroPressure,
    this.spotHr,
    this.spotSpo2,
    required this.batteryLevel,
    required this.isCharging,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'ambient_temp': ambientTemp,
        'ambient_humidity': ambientHumidity,
        'gas_trend_raw': gasTrendRaw,
        'baro_pressure': baroPressure,
        'spot_hr': spotHr,
        'spot_spo2': spotSpo2,
        'battery_level': batteryLevel,
        'is_charging': isCharging,
      };

  factory PuckTelemetryFrame.fromJson(Map<String, dynamic> json) {
    return PuckTelemetryFrame(
      timestamp: DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
      ambientTemp: (json['ambient_temp'] as num?)?.toDouble() ?? 25.0,
      ambientHumidity: (json['ambient_humidity'] as num?)?.toDouble() ?? 50.0,
      gasTrendRaw: json['gas_trend_raw'] as int? ?? 100,
      baroPressure: (json['baro_pressure'] as num?)?.toDouble() ?? 1013.25,
      spotHr: json['spot_hr'] as int?,
      spotSpo2: json['spot_spo2'] as int?,
      batteryLevel: json['battery_level'] as int? ?? 100,
      isCharging: json['is_charging'] as bool? ?? false,
    );
  }

  PuckTelemetryFrame copyWith({
    DateTime? timestamp,
    double? ambientTemp,
    double? ambientHumidity,
    int? gasTrendRaw,
    double? baroPressure,
    int? spotHr,
    int? spotSpo2,
    int? batteryLevel,
    bool? isCharging,
  }) {
    return PuckTelemetryFrame(
      timestamp: timestamp ?? this.timestamp,
      ambientTemp: ambientTemp ?? this.ambientTemp,
      ambientHumidity: ambientHumidity ?? this.ambientHumidity,
      gasTrendRaw: gasTrendRaw ?? this.gasTrendRaw,
      baroPressure: baroPressure ?? this.baroPressure,
      spotHr: spotHr ?? this.spotHr,
      spotSpo2: spotSpo2 ?? this.spotSpo2,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      isCharging: isCharging ?? this.isCharging,
    );
  }

  @override
  String toString() => jsonEncode(toJson());

  /// Check if the frame has valid spot check data
  bool get hasSpotCheckData => spotHr != null && spotSpo2 != null;

  /// Check if battery is critically low
  bool get isBatteryCritical => batteryLevel < 20;

  /// Get formatted battery status string
  String get batteryStatus {
    if (isCharging) return 'Charging';
    if (isBatteryCritical) return 'Critical';
    if (batteryLevel < 50) return 'Low';
    return 'Good';
  }
}

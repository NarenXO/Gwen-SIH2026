import 'dart:async';
import 'puck_telemetry_frame.dart';

/// Abstract interface for Puck Bridge Service
/// Defines the contract for both real BLE and mock implementations
abstract class IPuckBridgeService {
  /// Stream of telemetry frames from the Puck
  Stream<PuckTelemetryFrame> get telemetryStream;

  /// Stream of connection state changes
  Stream<PuckConnectionState> get connectionStateStream;

  /// Connect to the Puck device
  Future<void> connect();

  /// Disconnect from the Puck device
  Future<void> disconnect();

  /// Send mood command to Puck for LED/display updates
  /// Mood values: "calm", "worried", "alert", "emergency"
  Future<void> sendMood(String mood);

  /// Trigger alert on Puck hardware (haptic, buzzer, LED)
  /// Tier values: "GREEN", "AMBER", "RED"
  Future<void> triggerAlert(String tier);
}

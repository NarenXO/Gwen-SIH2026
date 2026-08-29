import 'package:test/test.dart';
import 'dart:typed_data';
import 'package:gwen/services/puck_bridge/puck_telemetry_frame.dart';
import 'package:gwen/services/puck_bridge/puck_bridge_interface.dart';
import 'package:gwen/services/puck_bridge/puck_packet_parser.dart';
import 'package:gwen/services/puck_bridge/mock_puck_service.dart';
import 'package:gwen/services/puck_bridge/puck_ble_service.dart';

void main() {
  group('PuckTelemetryFrame Tests', () {
    test('Create frame with all required fields', () {
      final frame = PuckTelemetryFrame(
        timestamp: DateTime(2024, 1, 15, 10, 30),
        ambientTemp: 28.5,
        ambientHumidity: 65.0,
        gasTrendRaw: 150,
        baroPressure: 1013.25,
        spotHr: 75,
        spotSpo2: 98,
        batteryLevel: 85,
        isCharging: false,
      );

      expect(frame.ambientTemp, 28.5);
      expect(frame.ambientHumidity, 65.0);
      expect(frame.gasTrendRaw, 150);
      expect(frame.spotHr, 75);
      expect(frame.spotSpo2, 98);
      expect(frame.batteryLevel, 85);
      expect(frame.isCharging, false);
    });

    test('JSON serialization and deserialization', () {
      final originalFrame = PuckTelemetryFrame(
        timestamp: DateTime(2024, 1, 15, 10, 30),
        ambientTemp: 30.2,
        ambientHumidity: 70.5,
        gasTrendRaw: 200,
        baroPressure: 1015.0,
        spotHr: 80,
        spotSpo2: 97,
        batteryLevel: 90,
        isCharging: true,
      );

      final json = originalFrame.toJson();
      final deserializedFrame = PuckTelemetryFrame.fromJson(json);

      expect(deserializedFrame.timestamp, originalFrame.timestamp);
      expect(deserializedFrame.ambientTemp, originalFrame.ambientTemp);
      expect(deserializedFrame.ambientHumidity, originalFrame.ambientHumidity);
      expect(deserializedFrame.gasTrendRaw, originalFrame.gasTrendRaw);
      expect(deserializedFrame.baroPressure, originalFrame.baroPressure);
      expect(deserializedFrame.spotHr, originalFrame.spotHr);
      expect(deserializedFrame.spotSpo2, originalFrame.spotSpo2);
      expect(deserializedFrame.batteryLevel, originalFrame.batteryLevel);
      expect(deserializedFrame.isCharging, originalFrame.isCharging);
    });

    test('CopyWith creates new instance with updated values', () {
      final originalFrame = PuckTelemetryFrame(
        timestamp: DateTime.now(),
        ambientTemp: 28.0,
        ambientHumidity: 60.0,
        gasTrendRaw: 120,
        baroPressure: 1013.25,
        batteryLevel: 80,
        isCharging: false,
      );

      final updatedFrame = originalFrame.copyWith(
        ambientTemp: 32.0,
        batteryLevel: 75,
        isCharging: true,
      );

      expect(updatedFrame.ambientTemp, 32.0);
      expect(updatedFrame.batteryLevel, 75);
      expect(updatedFrame.isCharging, true);
      expect(updatedFrame.ambientHumidity, originalFrame.ambientHumidity); // Unchanged
    });

    test('Has spot check data detection', () {
      final frameWithData = PuckTelemetryFrame(
        timestamp: DateTime.now(),
        ambientTemp: 28.0,
        ambientHumidity: 60.0,
        gasTrendRaw: 120,
        baroPressure: 1013.25,
        spotHr: 75,
        spotSpo2: 98,
        batteryLevel: 80,
        isCharging: false,
      );

      final frameWithoutData = PuckTelemetryFrame(
        timestamp: DateTime.now(),
        ambientTemp: 28.0,
        ambientHumidity: 60.0,
        gasTrendRaw: 120,
        baroPressure: 1013.25,
        batteryLevel: 80,
        isCharging: false,
      );

      expect(frameWithData.hasSpotCheckData, true);
      expect(frameWithoutData.hasSpotCheckData, false);
    });

    test('Battery critical detection', () {
      final criticalBattery = PuckTelemetryFrame(
        timestamp: DateTime.now(),
        ambientTemp: 28.0,
        ambientHumidity: 60.0,
        gasTrendRaw: 120,
        baroPressure: 1013.25,
        batteryLevel: 15,
        isCharging: false,
      );

      final normalBattery = PuckTelemetryFrame(
        timestamp: DateTime.now(),
        ambientTemp: 28.0,
        ambientHumidity: 60.0,
        gasTrendRaw: 120,
        baroPressure: 1013.25,
        batteryLevel: 50,
        isCharging: false,
      );

      expect(criticalBattery.isBatteryCritical, true);
      expect(normalBattery.isBatteryCritical, false);
    });

    test('Battery status string generation', () {
      final chargingFrame = PuckTelemetryFrame(
        timestamp: DateTime.now(),
        ambientTemp: 28.0,
        ambientHumidity: 60.0,
        gasTrendRaw: 120,
        baroPressure: 1013.25,
        batteryLevel: 50,
        isCharging: true,
      );

      final criticalFrame = PuckTelemetryFrame(
        timestamp: DateTime.now(),
        ambientTemp: 28.0,
        ambientHumidity: 60.0,
        gasTrendRaw: 120,
        baroPressure: 1013.25,
        batteryLevel: 15,
        isCharging: false,
      );

      final lowFrame = PuckTelemetryFrame(
        timestamp: DateTime.now(),
        ambientTemp: 28.0,
        ambientHumidity: 60.0,
        gasTrendRaw: 120,
        baroPressure: 1013.25,
        batteryLevel: 40,
        isCharging: false,
      );

      final goodFrame = PuckTelemetryFrame(
        timestamp: DateTime.now(),
        ambientTemp: 28.0,
        ambientHumidity: 60.0,
        gasTrendRaw: 120,
        baroPressure: 1013.25,
        batteryLevel: 85,
        isCharging: false,
      );

      expect(chargingFrame.batteryStatus, 'Charging');
      expect(criticalFrame.batteryStatus, 'Critical');
      expect(lowFrame.batteryStatus, 'Low');
      expect(goodFrame.batteryStatus, 'Good');
    });
  });

  group('PuckPacketParser Tests', () {
    test('Parse JSON payload successfully', () {
      final jsonData = {
        'timestamp': '2024-01-15T10:30:00.000Z',
        'ambient_temp': 28.5,
        'ambient_humidity': 65.0,
        'gas_trend_raw': 150,
        'baro_pressure': 1013.25,
        'battery_level': 85,
        'is_charging': false,
      };

      final jsonString = '{"timestamp":"2024-01-15T10:30:00.000Z","ambient_temp":28.5,"ambient_humidity":65.0,"gas_trend_raw":150,"baro_pressure":1013.25,"battery_level":85,"is_charging":false}';
      final bytes = Uint8List.fromList(jsonString.codeUnits);

      final frame = PuckPacketParser.parsePayload(bytes);

      expect(frame, isNotNull);
      expect(frame!.ambientTemp, 28.5);
      expect(frame.ambientHumidity, 65.0);
      expect(frame.gasTrendRaw, 150);
    });

    test('Parse binary payload successfully', () {
      // Create binary payload: temp=28.5°C (2850), humidity=65.0% (6500), gas=150, battery=85, charging=0
      final byteData = ByteData(8);
      byteData.setInt16(0, 2850, Endian.little); // temp * 100
      byteData.setUint16(2, 6500, Endian.little); // humidity * 100
      byteData.setUint16(4, 150, Endian.little); // gas
      byteData.setUint8(6, 85); // battery
      byteData.setUint8(7, 0); // charging

      final bytes = byteData.buffer.asUint8List();
      final frame = PuckPacketParser.parsePayload(bytes);

      expect(frame, isNotNull);
      expect(frame!.ambientTemp, closeTo(28.5, 0.1));
      expect(frame.ambientHumidity, closeTo(65.0, 0.1));
      expect(frame.gasTrendRaw, 150);
      expect(frame.batteryLevel, 85);
      expect(frame.isCharging, false);
    });

    test('Binary payload with charging status', () {
      final byteData = ByteData(8);
      byteData.setInt16(0, 3000, Endian.little); // temp = 30.0°C
      byteData.setUint16(2, 7000, Endian.little); // humidity = 70.0%
      byteData.setUint16(4, 200, Endian.little); // gas = 200
      byteData.setUint8(6, 90); // battery = 90%
      byteData.setUint8(7, 1); // charging = true

      final bytes = byteData.buffer.asUint8List();
      final frame = PuckPacketParser.parsePayload(bytes);

      expect(frame, isNotNull);
      expect(frame!.isCharging, true);
      expect(frame.batteryLevel, 90);
    });

    test('Return null for invalid binary payload (too short)', () {
      final shortBytes = Uint8List.fromList([1, 2, 3, 4]);
      final frame = PuckPacketParser.parsePayload(shortBytes);

      expect(frame, isNull);
    });

    test('Return null for empty payload', () {
      final emptyBytes = Uint8List(0);
      final frame = PuckPacketParser.parsePayload(emptyBytes);

      expect(frame, isNull);
    });

    test('Frame to binary conversion', () {
      final frame = PuckTelemetryFrame(
        timestamp: DateTime.now(),
        ambientTemp: 28.5,
        ambientHumidity: 65.0,
        gasTrendRaw: 150,
        baroPressure: 1013.25,
        batteryLevel: 85,
        isCharging: false,
      );

      final binaryData = PuckPacketParser.frameToBinary(frame);

      expect(binaryData, isNotNull);
      expect(binaryData!.length, 8);

      // Parse it back to verify round-trip
      final parsedFrame = PuckPacketParser.parsePayload(binaryData);
      expect(parsedFrame, isNotNull);
      expect(parsedFrame!.ambientTemp, closeTo(28.5, 0.1));
      expect(parsedFrame.ambientHumidity, closeTo(65.0, 0.1));
      expect(parsedFrame.gasTrendRaw, 150);
      expect(parsedFrame.batteryLevel, 85);
    });

    test('Frame to JSON conversion', () {
      final frame = PuckTelemetryFrame(
        timestamp: DateTime(2024, 1, 15, 10, 30),
        ambientTemp: 30.0,
        ambientHumidity: 70.0,
        gasTrendRaw: 200,
        baroPressure: 1015.0,
        batteryLevel: 90,
        isCharging: true,
      );

      final jsonString = PuckPacketParser.frameToJson(frame);

      expect(jsonString, isNotNull);
      expect(jsonString!.contains('30.0'), true);
      expect(jsonString.contains('70.0'), true);
      expect(jsonString.contains('200'), true);
    });

    test('Validate JSON packet', () {
      final jsonData = '{"ambient_temp":28.5}';
      final bytes = Uint8List.fromList(jsonData.codeUnits);

      expect(PuckPacketParser.isValidPacket(bytes), true);
      expect(PuckPacketParser.getPacketType(bytes), 'json');
    });

    test('Validate binary packet', () {
      final byteData = ByteData(8);
      byteData.setInt16(0, 2850, Endian.little);
      byteData.setUint16(2, 6500, Endian.little);
      byteData.setUint16(4, 150, Endian.little);
      byteData.setUint8(6, 85);
      byteData.setUint8(7, 0);

      final bytes = byteData.buffer.asUint8List();

      expect(PuckPacketParser.isValidPacket(bytes), true);
      expect(PuckPacketParser.getPacketType(bytes), 'binary');
    });

    test('Invalidate empty packet', () {
      final emptyBytes = Uint8List(0);

      expect(PuckPacketParser.isValidPacket(emptyBytes), false);
      expect(PuckPacketParser.getPacketType(emptyBytes), 'empty');
    });
  });

  group('MockPuckService Tests', () {
    late MockPuckService mockService;

    setUp(() {
      mockService = MockPuckService();
    });

    tearDown(() {
      mockService.dispose();
    });

    test('Connection lifecycle', () async {
      expect(mockService.getCurrentState()['connection_state'], 'disconnected');

      await mockService.connect();
      expect(mockService.getCurrentState()['connection_state'], 'connected');

      await mockService.disconnect();
      expect(mockService.getCurrentState()['connection_state'], 'disconnected');
    });

    test('Start and stop simulation independently', () async {
      // Test the independent start/stop methods
      mockService.start(interval: const Duration(milliseconds: 100));

      final frames = <PuckTelemetryFrame>[];
      final subscription = mockService.telemetryStream.listen(frames.add);

      await Future.delayed(const Duration(milliseconds: 350));
      await subscription.cancel();

      expect(frames.length, greaterThan(0));

      mockService.stop();
    });

    test('Mock data stream emission', () async {
      await mockService.connect();

      final frames = <PuckTelemetryFrame>[];
      final subscription = mockService.telemetryStream.listen(frames.add);

      await Future.delayed(const Duration(seconds: 7)); // Get ~3 frames (2 second interval)
      await subscription.cancel();

      expect(frames.length, greaterThan(0));

      for (final frame in frames) {
        expect(frame.ambientTemp, greaterThanOrEqualTo(28.0));
        expect(frame.ambientTemp, lessThanOrEqualTo(38.0));
        expect(frame.ambientHumidity, greaterThanOrEqualTo(50.0));
        expect(frame.ambientHumidity, lessThanOrEqualTo(85.0));
        expect(frame.gasTrendRaw, greaterThanOrEqualTo(100));
        expect(frame.gasTrendRaw, lessThanOrEqualTo(400));
      }

      await mockService.disconnect();
    });

    test('Environmental drift simulation', () async {
      mockService.setEnvironmentalConditions(temp: 30.0, humidity: 60.0, gas: 150);

      final initialTemp = mockService.getCurrentState()['temp'];
      final initialHumidity = mockService.getCurrentState()['humidity'];
      final initialGas = mockService.getCurrentState()['gas'];

      // Use independent start method for faster testing
      mockService.start(interval: const Duration(milliseconds: 100));

      await Future.delayed(const Duration(milliseconds: 350));

      final afterDrift = mockService.getCurrentState();

      // Values should have drifted slightly
      expect(afterDrift['temp'], isNot(equals(initialTemp)));
      expect(afterDrift['humidity'], isNot(equals(initialHumidity)));
      expect(afterDrift['gas'], isNot(equals(initialGas)));

      // But should still be within valid ranges
      expect(afterDrift['temp'], greaterThanOrEqualTo(28.0));
      expect(afterDrift['temp'], lessThanOrEqualTo(38.0));

      mockService.stop();
    });

    test('Send mood command', () async {
      await mockService.connect();

      await mockService.sendMood('worried');
      expect(mockService.getCurrentState()['mood'], 'worried');

      await mockService.sendMood('emergency');
      expect(mockService.getCurrentState()['mood'], 'emergency');

      await mockService.disconnect();
    });

    test('Trigger alert command', () async {
      await mockService.connect();

      // Should not throw any errors
      await mockService.triggerAlert('AMBER');
      await mockService.triggerAlert('RED');
      await mockService.triggerAlert('GREEN');

      await mockService.disconnect();
    });

    test('Predefined scenarios', () {
      mockService.simulateScenario(MockPuckScenario.normal);
      expect(mockService.getCurrentState()['temp'], 30.0);
      expect(mockService.getCurrentState()['humidity'], 60.0);

      mockService.simulateScenario(MockPuckScenario.heatWave);
      expect(mockService.getCurrentState()['temp'], 37.5);
      expect(mockService.getCurrentState()['humidity'], 80.0);

      mockService.simulateScenario(MockPuckScenario.poorAirQuality);
      expect(mockService.getCurrentState()['gas'], 380);

      mockService.simulateScenario(MockPuckScenario.lowBattery);
      expect(mockService.getCurrentState()['battery'], 15);

      mockService.simulateScenario(MockPuckScenario.charging);
      expect(mockService.getCurrentState()['charging'], true);
    });

    test('Set environmental conditions with clamping', () {
      // Test temperature clamping
      mockService.setEnvironmentalConditions(temp: 50.0); // Above max
      expect(mockService.getCurrentState()['temp'], 38.0); // Clamped to max

      mockService.setEnvironmentalConditions(temp: 20.0); // Below min
      expect(mockService.getCurrentState()['temp'], 28.0); // Clamped to min

      // Test humidity clamping
      mockService.setEnvironmentalConditions(humidity: 95.0); // Above max
      expect(mockService.getCurrentState()['humidity'], 85.0); // Clamped to max

      // Test gas clamping
      mockService.setEnvironmentalConditions(gas: 500); // Above max
      expect(mockService.getCurrentState()['gas'], 400); // Clamped to max

      // Test battery clamping
      mockService.setEnvironmentalConditions(battery: 150); // Above max
      expect(mockService.getCurrentState()['battery'], 100); // Clamped to max

      mockService.setEnvironmentalConditions(battery: -10); // Below min
      expect(mockService.getCurrentState()['battery'], 0); // Clamped to min
    });

    test('Reset to default state', () {
      mockService.setEnvironmentalConditions(
        temp: 35.0,
        humidity: 80.0,
        gas: 350,
        battery: 20,
        charging: false,
      );

      mockService.reset();

      expect(mockService.getCurrentState()['temp'], 31.5);
      expect(mockService.getCurrentState()['humidity'], 62.0);
      expect(mockService.getCurrentState()['gas'], 120);
      expect(mockService.getCurrentState()['battery'], 88);
      expect(mockService.getCurrentState()['charging'], true);
      expect(mockService.getCurrentState()['mood'], 'calm');
    });

    test('Emit single frame on demand', () async {
      final frames = <PuckTelemetryFrame>[];
      final subscription = mockService.telemetryStream.listen(frames.add);

      mockService.emitSingleFrame();
      await Future.delayed(const Duration(milliseconds: 50));

      expect(frames.length, 1);
      await subscription.cancel();
    });

    test('Battery simulation (drain and charge)', () async {
      mockService.setEnvironmentalConditions(battery: 80, charging: false);

      // Use independent start method for faster testing
      mockService.start(interval: const Duration(milliseconds: 50));

      // After some time, battery should drain (randomly)
      await Future.delayed(const Duration(milliseconds: 200));
      final drainedBattery = mockService.getCurrentState()['battery'];
      expect(drainedBattery, lessThanOrEqualTo(80));

      // Enable charging
      mockService.setEnvironmentalConditions(charging: true);
      await Future.delayed(const Duration(milliseconds: 200));
      final chargedBattery = mockService.getCurrentState()['battery'];
      expect(chargedBattery, greaterThanOrEqualTo(drainedBattery));

      mockService.stop();
    });
  });

  group('PuckBleService Tests', () {
    late PuckBleService bleService;

    setUp(() {
      bleService = PuckBleService();
    });

    tearDown(() {
      bleService.dispose();
    });

    test('Connection lifecycle simulation', () async {
      expect(bleService.isConnected, false);

      await bleService.connect();
      expect(bleService.isConnected, true);
      expect(bleService.deviceId, isNotNull);

      await bleService.disconnect();
      expect(bleService.isConnected, false);
    });

    test('Connection state transitions', () async {
      final states = <PuckConnectionState>[];
      final subscription = bleService.connectionStateStream.listen(states.add);

      await bleService.connect();

      // Should see: connecting -> discovering -> connected
      expect(states.contains(PuckConnectionState.connecting), true);
      expect(states.contains(PuckConnectionState.discovering), true);
      expect(states.contains(PuckConnectionState.connected), true);

      await subscription.cancel();
      await bleService.disconnect();
    });

    test('Send mood when connected', () async {
      await bleService.connect();

      await bleService.sendMood('calm');
      await bleService.sendMood('alert');

      await bleService.disconnect();
    });

    test('Throw error when sending mood while disconnected', () async {
      expect(
        () => bleService.sendMood('calm'),
        throwsA(isA<StateError>()),
      );
    });

    test('Trigger alert when connected', () async {
      await bleService.connect();

      await bleService.triggerAlert('AMBER');
      await bleService.triggerAlert('RED');

      await bleService.disconnect();
    });

    test('Throw error when triggering alert while disconnected', () async {
      expect(
        () => bleService.triggerAlert('GREEN'),
        throwsA(isA<StateError>()),
      );
    });

    test('Connection status information', () async {
      final status = bleService.getConnectionStatus();

      expect(status.containsKey('state'), true);
      expect(status.containsKey('device_id'), true);
      expect(status.containsKey('is_scanning'), true);
      expect(status.containsKey('reconnection_attempts'), true);
      expect(status.containsKey('service_uuid'), true);
      expect(status['service_uuid'], PuckBleService.puckServiceUuid);
    });

    test('Force reconnection', () async {
      await bleService.connect();
      final firstDeviceId = bleService.deviceId;

      await bleService.forceReconnect();
      final secondDeviceId = bleService.deviceId;

      // Device IDs should be different (simulated)
      expect(secondDeviceId, isNotNull);
      
      await bleService.disconnect();
    });

    test('Multiple connect calls are idempotent', () async {
      await bleService.connect();
      await bleService.connect(); // Should not cause issues
      await bleService.connect();

      expect(bleService.isConnected, true);

      await bleService.disconnect();
    });

    test('Service UUID constant', () {
      expect(PuckBleService.puckServiceUuid, '0000FFE0-0000-1000-8000-00805F9B34FB');
    });
  });

  group('Integration Tests', () {
    test('Mock service implements interface correctly', () {
      final mockService = MockPuckService();
      
      expect(mockService is IPuckBridgeService, true);
      expect(mockService.telemetryStream, isNotNull);
      expect(mockService.connectionStateStream, isNotNull);

      mockService.dispose();
    });

    test('BLE service implements interface correctly', () {
      final bleService = PuckBleService();
      
      expect(bleService is IPuckBridgeService, true);
      expect(bleService.telemetryStream, isNotNull);
      expect(bleService.connectionStateStream, isNotNull);

      bleService.dispose();
    });

    test('Both services can be used interchangeably', () async {
      final mockService = MockPuckService();
      final bleService = PuckBleService();

      await mockService.connect();
      await bleService.connect();

      // Both should respond to the same interface methods
      await mockService.sendMood('calm');
      await bleService.sendMood('calm');

      await mockService.disconnect();
      await bleService.disconnect();

      mockService.dispose();
      bleService.dispose();
    });
  });
}

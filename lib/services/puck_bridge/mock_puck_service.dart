import 'dart:async';
import 'dart:math';
import 'puck_bridge_interface.dart';
import 'puck_telemetry_frame.dart';

class MockPuckService implements IPuckBridgeService {
  final _telemetryController = StreamController<PuckTelemetryFrame>.broadcast();
  final _connectionController = StreamController<PuckConnectionState>.broadcast();
  Timer? _simulationTimer;
  final Random _random = Random();

  // Mock environmental state
  double _currentTemp = 31.5;
  double _currentHumidity = 62.0;
  int _currentGas = 120;
  int _battery = 88;
  bool _isCharging = true;
  String _currentMood = "calm";
  PuckConnectionState _currentState = PuckConnectionState.disconnected;

  // Realistic environmental drift parameters
  static const double minTemp = 28.0;
  static const double maxTemp = 38.0;
  static const double minHumidity = 50.0;
  static const double maxHumidity = 85.0;
  static const int minGas = 100;
  static const int maxGas = 400;
  static const double tempDrift = 0.4;
  static const double humidityDrift = 0.6;
  static const int gasDrift = 5;

  @override
  Stream<PuckTelemetryFrame> get telemetryStream => _telemetryController.stream;

  @override
  Stream<PuckConnectionState> get connectionStateStream => _connectionController.stream;

  @override
  Future<void> connect() async {
    _updateState(PuckConnectionState.connecting);
    await Future.delayed(const Duration(milliseconds: 600));
    _updateState(PuckConnectionState.connected);

    _startSimulation();
  }

  /// Start the mock simulation (separate from connect for testing flexibility)
  void start({Duration interval = const Duration(seconds: 2)}) {
    _startSimulation(interval: interval);
  }

  void _startSimulation({Duration interval = const Duration(seconds: 2)}) {
    _simulationTimer?.cancel();
    _simulationTimer = Timer.periodic(interval, (_) => _emitMockData());
  }

  /// Stop the mock simulation
  void stop() {
    _simulationTimer?.cancel();
  }

  @override
  Future<void> disconnect() async {
    stop();
    _updateState(PuckConnectionState.disconnected);
  }

  @override
  Future<void> sendMood(String mood) async {
    _currentMood = mood;
    print('[MOCK PUCK] LED & Display updated to Mood: $mood');
    
    // Simulate hardware response delay
    await Future.delayed(const Duration(milliseconds: 100));
  }

  @override
  Future<void> triggerAlert(String tier) async {
    print('[MOCK PUCK] HARDWARE HAPTIC/BUZZER TRIGGERED! Tier: $tier');
    
    // Simulate different alert patterns based on tier
    switch (tier.toUpperCase()) {
      case 'GREEN':
        print('[MOCK PUCK] Gentle pulse pattern');
        break;
      case 'AMBER':
        print('[MOCK PUCK] Warning pattern: 3 short beeps');
        break;
      case 'RED':
        print('[MOCK PUCK] Emergency pattern: continuous SOS');
        break;
    }
    
    await Future.delayed(const Duration(milliseconds: 200));
  }

  void _emitMockData() {
    // Apply realistic environmental drift
    _currentTemp += (_random.nextDouble() * tempDrift * 2) - tempDrift;
    _currentTemp = _clampValue(_currentTemp, minTemp, maxTemp);

    _currentHumidity += (_random.nextDouble() * humidityDrift * 2) - humidityDrift;
    _currentHumidity = _clampValue(_currentHumidity, minHumidity, maxHumidity);

    _currentGas += _random.nextInt(gasDrift * 2) - gasDrift;
    _currentGas = _clampIntValue(_currentGas, minGas, maxGas);

    // Simulate battery drain
    if (!_isCharging && _random.nextDouble() < 0.1) {
      _battery = max(0, _battery - 1);
    }

    // Simulate charging
    if (_isCharging && _battery < 100 && _random.nextDouble() < 0.3) {
      _battery = min(100, _battery + 1);
    }

    final frame = PuckTelemetryFrame(
      timestamp: DateTime.now(),
      ambientTemp: double.parse(_currentTemp.toStringAsFixed(1)),
      ambientHumidity: double.parse(_currentHumidity.toStringAsFixed(1)),
      gasTrendRaw: _currentGas,
      baroPressure: 1012.8 + (_random.nextDouble() * 2.0 - 1.0),
      batteryLevel: _battery,
      isCharging: _isCharging,
    );

    _telemetryController.add(frame);
  }

  /// Helper method to clamp double values
  double _clampValue(double value, double min, double max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  /// Helper method to clamp int values
  int _clampIntValue(int value, int min, int max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  void _updateState(PuckConnectionState state) {
    _currentState = state;
    _connectionController.add(state);
  }

  /// Set specific environmental values for testing scenarios
  void setEnvironmentalConditions({
    double? temp,
    double? humidity,
    int? gas,
    int? battery,
    bool? charging,
  }) {
    if (temp != null) {
      _currentTemp = _clampValue(temp, minTemp, maxTemp);
    }
    if (humidity != null) {
      _currentHumidity = _clampValue(humidity, minHumidity, maxHumidity);
    }
    if (gas != null) {
      _currentGas = _clampIntValue(gas, minGas, maxGas);
    }
    if (battery != null) {
      _battery = _clampIntValue(battery, 0, 100);
    }
    if (charging != null) {
      _isCharging = charging;
    }
  }

  /// Simulate specific test scenarios
  void simulateScenario(MockPuckScenario scenario) {
    switch (scenario) {
      case MockPuckScenario.normal:
        setEnvironmentalConditions(
          temp: 30.0,
          humidity: 60.0,
          gas: 120,
          battery: 85,
          charging: false,
        );
        break;
      case MockPuckScenario.heatWave:
        setEnvironmentalConditions(
          temp: 37.5,
          humidity: 80.0,
          gas: 350,
          battery: 70,
          charging: false,
        );
        break;
      case MockPuckScenario.poorAirQuality:
        setEnvironmentalConditions(
          temp: 32.0,
          humidity: 55.0,
          gas: 380,
          battery: 90,
          charging: true,
        );
        break;
      case MockPuckScenario.lowBattery:
        setEnvironmentalConditions(
          temp: 29.0,
          humidity: 58.0,
          gas: 110,
          battery: 15,
          charging: false,
        );
        break;
      case MockPuckScenario.charging:
        setEnvironmentalConditions(
          temp: 28.5,
          humidity: 52.0,
          gas: 105,
          battery: 45,
          charging: true,
        );
        break;
    }
  }

  /// Get current mock state
  Map<String, dynamic> getCurrentState() {
    return {
      'temp': _currentTemp,
      'humidity': _currentHumidity,
      'gas': _currentGas,
      'battery': _battery,
      'charging': _isCharging,
      'mood': _currentMood,
      'connection_state': _currentState.name,
    };
  }

  /// Reset to default state
  void reset() {
    _currentTemp = 31.5;
    _currentHumidity = 62.0;
    _currentGas = 120;
    _battery = 88;
    _isCharging = true;
    _currentMood = "calm";
  }

  /// Emit a single frame immediately (useful for testing)
  void emitSingleFrame() {
    _emitMockData();
  }

  void dispose() {
    _simulationTimer?.cancel();
    _telemetryController.close();
    _connectionController.close();
  }
}

/// Predefined test scenarios for mock Puck
enum MockPuckScenario {
  normal,
  heatWave,
  poorAirQuality,
  lowBattery,
  charging,
}

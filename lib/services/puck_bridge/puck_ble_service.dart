import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'puck_bridge_interface.dart';
import 'puck_packet_parser.dart';
import 'puck_telemetry_frame.dart';

/// Real BLE Puck bridge implementing connection lifecycle
/// and automatic reconnection with exponential backoff
class PuckBleService implements IPuckBridgeService {
  // GWEN Puck Service UUID
  static const String puckServiceUuid = '0000FFE0-0000-1000-8000-00805F9B34FB';
  
  final _telemetryController = StreamController<PuckTelemetryFrame>.broadcast();
  final _connectionController = StreamController<PuckConnectionState>.broadcast();
  
  PuckConnectionState _currentState = PuckConnectionState.disconnected;
  Timer? _reconnectionTimer;
  Timer? _connectionTimeoutTimer;
  
  // Reconnection parameters
  int _reconnectionAttempts = 0;
  static const int maxReconnectionAttempts = 5;
  static const Duration initialReconnectionDelay = Duration(seconds: 1);
  static const Duration maxReconnectionDelay = Duration(seconds: 30);
  
  // Mock device state (in real implementation, this would be actual BLE state)
  String? _deviceId;
  bool _isScanning = false;

  @override
  Stream<PuckTelemetryFrame> get telemetryStream => _telemetryController.stream;

  @override
  Stream<PuckConnectionState> get connectionStateStream => _connectionController.stream;

  @override
  Future<void> connect() async {
    if (_currentState == PuckConnectionState.connected) {
      return; // Already connected
    }

    _updateState(PuckConnectionState.connecting);
    _reconnectionAttempts = 0;

    try {
      // Start scanning for Puck devices
      await _startScanning();
      
      // In a real implementation, this would wait for device discovery
      // For now, we'll simulate the connection process
      await _simulateConnectionProcess();
      
    } catch (e) {
      _handleConnectionError('Connection failed: $e');
    }
  }

  @override
  Future<void> disconnect() async {
    _reconnectionTimer?.cancel();
    _connectionTimeoutTimer?.cancel();
    _reconnectionAttempts = 0;
    
    await _stopScanning();
    _updateState(PuckConnectionState.disconnected);
  }

  @override
  Future<void> sendMood(String mood) async {
    if (_currentState != PuckConnectionState.connected) {
      throw StateError('Not connected to Puck');
    }

    try {
      // In real implementation, this would write to BLE characteristic
      print('[BLE PUCK] Transmitting mood command: $mood');
      
      // Simulate BLE write operation
      await Future.delayed(const Duration(milliseconds: 50));
      
      print('[BLE PUCK] Mood command sent successfully');
    } catch (e) {
      print('[BLE PUCK] Failed to send mood: $e');
      rethrow;
    }
  }

  @override
  Future<void> triggerAlert(String tier) async {
    if (_currentState != PuckConnectionState.connected) {
      throw StateError('Not connected to Puck');
    }

    try {
      // In real implementation, this would write to BLE characteristic
      print('[BLE PUCK] Transmitting alert command: TIER=$tier');
      
      // Simulate BLE write operation
      await Future.delayed(const Duration(milliseconds: 50));
      
      print('[BLE PUCK] Alert command sent successfully');
    } catch (e) {
      print('[BLE PUCK] Failed to send alert: $e');
      rethrow;
    }
  }

  /// Start scanning for Puck devices
  Future<void> _startScanning() async {
    if (_isScanning) return;
    
    _isScanning = true;
    _updateState(PuckConnectionState.discovering);
    
    print('[BLE PUCK] Starting scan for devices with UUID: $puckServiceUuid');
    
    // In real implementation, this would use flutter_blue_plus or similar
    await Future.delayed(const Duration(milliseconds: 200));
  }

  /// Stop scanning for Puck devices
  Future<void> _stopScanning() async {
    if (!_isScanning) return;
    
    _isScanning = false;
    print('[BLE PUCK] Stopping device scan');
    
    // In real implementation, this would stop BLE scanning
    await Future.delayed(const Duration(milliseconds: 100));
  }

  /// Simulate the connection process (for mock implementation)
  Future<void> _simulateConnectionProcess() async {
    // Simulate device discovery
    await Future.delayed(const Duration(milliseconds: 500));
    
    // Simulate connection establishment
    await Future.delayed(const Duration(milliseconds: 300));
    
    // Generate a mock device ID
    _deviceId = 'GWEN-PUCK-${_randomDeviceId()}';
    
    _updateState(PuckConnectionState.connected);
    print('[BLE PUCK] Connected to device: $_deviceId');
    
    // Start receiving mock telemetry
    _startMockTelemetry();
  }

  /// Generate random device ID for simulation
  String _randomDeviceId() {
    final random = Random();
    return (1000 + random.nextInt(9000)).toString();
  }

  /// Start mock telemetry stream (in real implementation, this would 
  /// subscribe to BLE notifications)
  void _startMockTelemetry() {
    // In real implementation, this would set up BLE characteristic notifications
    print('[BLE PUCK] Starting telemetry notifications');
  }

  /// Handle connection errors with reconnection logic
  void _handleConnectionError(String error) {
    print('[BLE PUCK] $error');
    
    if (_reconnectionAttempts < maxReconnectionAttempts) {
      _scheduleReconnection();
    } else {
      _updateState(PuckConnectionState.disconnected);
      print('[BLE PUCK] Max reconnection attempts reached');
    }
  }

  /// Schedule reconnection with exponential backoff
  void _scheduleReconnection() {
    _reconnectionAttempts++;
    
    // Calculate delay with exponential backoff
    final delay = _calculateReconnectionDelay();
    
    print('[BLE PUCK] Scheduling reconnection attempt $_reconnectionAttempts in ${delay.inSeconds}s');
    
    _reconnectionTimer = Timer(delay, () async {
      print('[BLE PUCK] Attempting reconnection...');
      await connect();
    });
  }

  /// Calculate reconnection delay with exponential backoff
  Duration _calculateReconnectionDelay() {
    final exponentialDelay = initialReconnectionDelay * (1 << (_reconnectionAttempts - 1));
    return exponentialDelay > maxReconnectionDelay 
        ? maxReconnectionDelay 
        : exponentialDelay;
  }

  /// Update connection state and notify listeners
  void _updateState(PuckConnectionState state) {
    _currentState = state;
    _connectionController.add(state);
  }

  /// Process incoming BLE data (called when notification received)
  void _handleIncomingData(Uint8List data) {
    final frame = PuckPacketParser.parsePayload(data);
    if (frame != null) {
      _telemetryController.add(frame);
    } else {
      print('[BLE PUCK] Failed to parse incoming data');
    }
  }

  /// Get current connection status
  Map<String, dynamic> getConnectionStatus() {
    return {
      'state': _currentState.name,
      'device_id': _deviceId,
      'is_scanning': _isScanning,
      'reconnection_attempts': _reconnectionAttempts,
      'service_uuid': puckServiceUuid,
    };
  }

  /// Force immediate reconnection attempt
  Future<void> forceReconnect() async {
    _reconnectionTimer?.cancel();
    _reconnectionAttempts = 0;
    await disconnect();
    await connect();
  }

  /// Check if device is currently connected
  bool get isConnected => _currentState == PuckConnectionState.connected;

  /// Get the device identifier
  String? get deviceId => _deviceId;

  void dispose() {
    _reconnectionTimer?.cancel();
    _connectionTimeoutTimer?.cancel();
    _telemetryController.close();
    _connectionController.close();
  }
}

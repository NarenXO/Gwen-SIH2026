import 'dart:async';
import 'dart:convert';
import 'fall_detection_service.dart';
import 'sos_outbox_queue.dart';
import '../mesh/meshtastic_mesh_service.dart';
import '../../backend/risk_engine/risk_models.dart';

/// Simple position representation
class Position {
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final double accuracy;
  final double altitude;
  final double altitudeAccuracy;
  final double heading;
  final double headingAccuracy;
  final double speed;
  final double speedAccuracy;

  Position({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.accuracy = 0.0,
    this.altitude = 0.0,
    this.altitudeAccuracy = 0.0,
    this.heading = 0.0,
    this.headingAccuracy = 0.0,
    this.speed = 0.0,
    this.speedAccuracy = 0.0,
  });
}

/// SOS dispatch states
enum SosState {
  idle,
  countdown,
  dispatched,
  cancelled,
  resolved,
}

/// Emergency contact information
class EmergencyContact {
  final String name;
  final String phoneNumber;
  final String? relationship;

  EmergencyContact({
    required this.name,
    required this.phoneNumber,
    this.relationship,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone_number': phoneNumber,
        'relationship': relationship,
      };

  factory EmergencyContact.fromJson(Map<String, dynamic> json) => EmergencyContact(
        name: json['name'] as String,
        phoneNumber: json['phone_number'] as String,
        relationship: json['relationship'] as String?,
      );
}

/// SOS dispatch payload
class SosPayload {
  final String id;
  final DateTime timestamp;
  final Position location;
  final String riskTier;
  final String primaryRisk;
  final String guidanceText;
  final String? heartRate;
  final String? spo2;
  final String message;
  final List<EmergencyContact> contacts;
  final FallEvent? fallEvent;

  SosPayload({
    required this.id,
    required this.timestamp,
    required this.location,
    required this.riskTier,
    required this.primaryRisk,
    required this.guidanceText,
    this.heartRate,
    this.spo2,
    required this.message,
    required this.contacts,
    this.fallEvent,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'location': {
          'latitude': location.latitude,
          'longitude': location.longitude,
          'accuracy': location.accuracy,
          'altitude': location.altitude,
          'speed': location.speed,
        },
        'risk_tier': riskTier,
        'primary_risk': primaryRisk,
        'guidance_text': guidanceText,
        'heart_rate': heartRate,
        'spo2': spo2,
        'message': message,
        'contacts': contacts.map((c) => c.toJson()).toList(),
        'fall_event': fallEvent?.toJson(),
      };

  String toSmsMessage() {
    final locationText = '📍 ${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}';
    final riskText = '⚠️ $riskTier - $primaryRisk';
    final timeText = '🕐 ${timestamp.toLocal().toString().substring(0, 16)}';
    
    var sms = 'SOS ALERT\n$timeText\n$locationText\n$riskText\n$message';
    
    if (fallEvent != null) {
      sms += '\n🚨 FALL DETECTED';
    }
    
    return sms;
  }

  String toMeshPacket() {
    return jsonEncode({
      'type': 'sos',
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'lat': location.latitude,
      'lng': location.longitude,
      'risk_tier': riskTier,
      'primary_risk': primaryRisk,
      'message': message,
    });
  }

  factory SosPayload.fromJson(Map<String, dynamic> json) {
    final locationData = json['location'] as Map<String, dynamic>;
    return SosPayload(
      id: json['id'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      location: Position(
        latitude: locationData['latitude'] as double,
        longitude: locationData['longitude'] as double,
        timestamp: DateTime.now(),
        accuracy: locationData['accuracy'] as double? ?? 0.0,
        altitude: locationData['altitude'] as double? ?? 0.0,
        altitudeAccuracy: locationData['altitudeAccuracy'] as double? ?? 0.0,
        heading: locationData['heading'] as double? ?? 0.0,
        headingAccuracy: locationData['headingAccuracy'] as double? ?? 0.0,
        speed: locationData['speed'] as double? ?? 0.0,
        speedAccuracy: locationData['speedAccuracy'] as double? ?? 0.0,
      ),
      riskTier: json['risk_tier'] as String,
      primaryRisk: json['primary_risk'] as String,
      guidanceText: json['guidance_text'] as String,
      heartRate: json['heart_rate'] as String?,
      spo2: json['spo2'] as String?,
      message: json['message'] as String,
      contacts: (json['contacts'] as List)
          .map((c) => EmergencyContact.fromJson(c as Map<String, dynamic>))
          .toList(),
      fallEvent: json['fall_event'] != null
          ? FallEvent.fromJson(json['fall_event'] as Map<String, dynamic>)
          : null,
    );
  }
}

/// SMS service abstraction
abstract class SmsService {
  Future<bool> sendSms(String phoneNumber, String message);
  Future<bool> hasCellularConnectivity();
}

/// SOS escalation service with multi-path routing
class SosEscalationService {
  final SmsService _smsService;
  final SosOutboxQueue _outboxQueue;
  final IMeshService _meshService;
  final Duration _countdownDuration;

  SosState _currentState = SosState.idle;
  Timer? _countdownTimer;
  SosPayload? _currentPayload;
  final StreamController<SosState> _stateController = StreamController<SosState>.broadcast();
  final StreamController<SosPayload> _payloadController = StreamController<SosPayload>.broadcast();

  SosEscalationService({
    required SmsService smsService,
    required SosOutboxQueue outboxQueue,
    required IMeshService meshService,
    Duration countdownDuration = const Duration(seconds: 10),
  })  : _smsService = smsService,
        _outboxQueue = outboxQueue,
        _meshService = meshService,
        _countdownDuration = countdownDuration;

  /// Stream of SOS state changes
  Stream<SosState> get stateStream => _stateController.stream;

  /// Stream of SOS payloads
  Stream<SosPayload> get payloadStream => _payloadController.stream;

  /// Current SOS state
  SosState get currentState => _currentState;

  /// Current SOS payload (if active)
  SosPayload? get currentPayload => _currentPayload;

  /// Start SOS countdown
  Future<void> startSosCountdown({
    required String message,
    required List<EmergencyContact> contacts,
    required RiskAssessmentOutput riskAssessment,
    FallEvent? fallEvent,
    Position? location,
  }) async {
    if (_currentState != SosState.idle) {
      return; // Already in progress
    }

    // Get current location
    final currentPosition = location ?? await _getCurrentLocation();

    // Create payload
    _currentPayload = SosPayload(
      id: _generateSosId(),
      timestamp: DateTime.now(),
      location: currentPosition,
      riskTier: riskAssessment.tier.name.toUpperCase(),
      primaryRisk: _formatPrimaryRisk(riskAssessment.primaryRisk),
      guidanceText: riskAssessment.guidanceText,
      message: message,
      contacts: contacts,
      fallEvent: fallEvent,
    );

    _setState(SosState.countdown);
    _payloadController.add(_currentPayload!);

    // Start countdown timer
    _countdownTimer = Timer(_countdownDuration, () {
      _dispatchSos();
    });
  }

  /// Cancel SOS countdown or active dispatch
  void cancelSos() {
    if (_currentState == SosState.idle) return;

    _countdownTimer?.cancel();
    _setState(SosState.cancelled);
    _currentPayload = null;
  }

  /// Immediately dispatch SOS (skip countdown)
  Future<void> dispatchImmediateSos({
    required String message,
    required List<EmergencyContact> contacts,
    required RiskAssessmentOutput riskAssessment,
    FallEvent? fallEvent,
    Position? location,
  }) async {
    _countdownTimer?.cancel();

    // Get current location
    final currentPosition = location ?? await _getCurrentLocation();

    // Create payload
    _currentPayload = SosPayload(
      id: _generateSosId(),
      timestamp: DateTime.now(),
      location: currentPosition,
      riskTier: riskAssessment.tier.name.toUpperCase(),
      primaryRisk: _formatPrimaryRisk(riskAssessment.primaryRisk),
      guidanceText: riskAssessment.guidanceText,
      message: message,
      contacts: contacts,
      fallEvent: fallEvent,
    );

    await _dispatchSos();
  }

  /// Mark SOS as resolved
  void resolveSos() {
    if (_currentState != SosState.dispatched) return;

    _setState(SosState.resolved);
    _currentPayload = null;
  }

  /// Dispatch SOS using multi-path routing
  Future<void> _dispatchSos() async {
    if (_currentPayload == null) return;

    _setState(SosState.dispatched);

    // Path 1: Cellular SMS (if available)
    final hasCellular = await _smsService.hasCellularConnectivity();
    if (hasCellular) {
      await _sendCellularSms();
    } else {
      // Path 2: Add to offline queue
      await _outboxQueue.enqueuePayload(_currentPayload!);
    }

    // Path 3: Parallel mesh broadcast (always attempted)
    await _broadcastMeshSos();
  }

  /// Send SMS via cellular
  Future<void> _sendCellularSms() async {
    if (_currentPayload == null) return;

    final smsMessage = _currentPayload!.toSmsMessage();
    var successCount = 0;

    for (final contact in _currentPayload!.contacts) {
      try {
        final success = await _smsService.sendSms(contact.phoneNumber, smsMessage);
        if (success) successCount++;
      } catch (e) {
        // Continue with other contacts even if one fails
        continue;
      }
    }

    // If all SMS failed, add to queue for retry
    if (successCount == 0) {
      await _outboxQueue.enqueuePayload(_currentPayload!);
    }
  }

  /// Broadcast SOS over mesh network
  Future<void> _broadcastMeshSos() async {
    if (_currentPayload == null) return;

    try {
      final meshPacket = _currentPayload!.toMeshPacket();
      await _meshService.broadcastEmergencyMessage(meshPacket);
    } catch (e) {
      // Mesh failure doesn't block the overall SOS dispatch
      // Log error for debugging
    }
  }

  /// Get current GPS location (mock implementation)
  Future<Position> _getCurrentLocation() async {
    // In production, this would use actual location services
    // For now, return default location
    return Position(
      latitude: 37.7749, // Default to San Francisco
      longitude: -122.4194,
      timestamp: DateTime.now(),
      accuracy: 10.0,
    );
  }

  /// Set SOS state and notify listeners
  void _setState(SosState newState) {
    _currentState = newState;
    _stateController.add(newState);
  }

  /// Generate unique SOS ID
  String _generateSosId() {
    return 'SOS-${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Format primary risk for display
  String _formatPrimaryRisk(PrimaryRisk risk) {
    switch (risk) {
      case PrimaryRisk.heatStress:
        return 'Heat Stress';
      case PrimaryRisk.respiratory:
        return 'Respiratory Risk';
      case PrimaryRisk.cardio:
        return 'Cardio Strain';
      case PrimaryRisk.fatigue:
        return 'Fatigue / Exhaustion';
      case PrimaryRisk.none:
        return 'None';
    }
  }

  /// Get remaining countdown time
  Duration? get remainingCountdown {
    if (_currentState != SosState.countdown || _countdownTimer == null) {
      return null;
    }
    // This is approximate since Timer doesn't expose remaining time
    return _countdownDuration; // Would need actual timer tracking for precise value
  }

  /// Dispose resources
  void dispose() {
    _countdownTimer?.cancel();
    _stateController.close();
    _payloadController.close();
  }
}

/// Mock SMS service for testing
class MockSmsService implements SmsService {
  final List<String> sentMessages = [];
  bool _hasConnectivity = true;
  final bool Function()? _connectivityProvider;

  MockSmsService({
    bool hasConnectivity = true,
    bool Function()? connectivityProvider,
  })  : _hasConnectivity = hasConnectivity,
        _connectivityProvider = connectivityProvider;

  @override
  Future<bool> sendSms(String phoneNumber, String message) async {
    sentMessages.add('$phoneNumber: $message');
    return _hasConnectivity;
  }

  @override
  Future<bool> hasCellularConnectivity() async {
    return _connectivityProvider?.call() ?? _hasConnectivity;
  }

  /// Set connectivity state for testing
  void setConnectivity(bool connected) {
    _hasConnectivity = connected;
  }

  /// Clear sent messages for testing
  void clear() {
    sentMessages.clear();
  }
}

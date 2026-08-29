import 'dart:async';
import 'dart:convert';
import 'dart:math';

/// Mesh node information
class MeshNode {
  final String nodeId;
  final String nodeName;
  final double? latitude;
  final double? longitude;
  final DateTime lastSeen;
  final int batteryLevel;
  final int hopCount;
  final String? riskTier;

  MeshNode({
    required this.nodeId,
    required this.nodeName,
    this.latitude,
    this.longitude,
    required this.lastSeen,
    this.batteryLevel = 100,
    this.hopCount = 0,
    this.riskTier,
  });

  Map<String, dynamic> toJson() => {
        'node_id': nodeId,
        'node_name': nodeName,
        'latitude': latitude,
        'longitude': longitude,
        'last_seen': lastSeen.toIso8601String(),
        'battery_level': batteryLevel,
        'hop_count': hopCount,
        'risk_tier': riskTier,
      };

  factory MeshNode.fromJson(Map<String, dynamic> json) => MeshNode(
        nodeId: json['node_id'] as String,
        nodeName: json['node_name'] as String,
        latitude: json['latitude'] as double?,
        longitude: json['longitude'] as double?,
        lastSeen: DateTime.parse(json['last_seen'] as String),
        batteryLevel: json['battery_level'] as int? ?? 100,
        hopCount: json['hop_count'] as int? ?? 0,
        riskTier: json['risk_tier'] as String?,
      );

  /// Check if node has location data
  bool get hasLocation => latitude != null && longitude != null;

  /// Check if node is nearby (within 1km)
  bool isNearby(double? myLat, double? myLng) {
    if (!hasLocation || myLat == null || myLng == null) return false;
    
    final distance = _calculateDistance(
      myLat,
      myLng,
      latitude!,
      longitude!,
    );
    
    return distance < 1.0; // Within 1km
  }

  /// Calculate distance between two coordinates in km
  double _calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    const double earthRadius = 6371; // km
    
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    
    final a = (sin(dLat / 2) * sin(dLat / 2)) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            (sin(dLng / 2) * sin(dLng / 2));
    
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    
    return earthRadius * c;
  }

  double _toRadians(double degrees) {
    return degrees * (pi / 180);
  }
}

/// Mesh message
class MeshMessage {
  final String messageId;
  final String senderNodeId;
  final String senderName;
  final String content;
  final DateTime timestamp;
  final int hopCount;
  final String? messageType;
  final Map<String, dynamic>? metadata;

  MeshMessage({
    required this.messageId,
    required this.senderNodeId,
    required this.senderName,
    required this.content,
    required this.timestamp,
    this.hopCount = 0,
    this.messageType,
    this.metadata,
  });

  Map<String, dynamic> toJson() => {
        'message_id': messageId,
        'sender_node_id': senderNodeId,
        'sender_name': senderName,
        'content': content,
        'timestamp': timestamp.toIso8601String(),
        'hop_count': hopCount,
        'message_type': messageType,
        'metadata': metadata,
      };

  factory MeshMessage.fromJson(Map<String, dynamic> json) => MeshMessage(
        messageId: json['message_id'] as String,
        senderNodeId: json['sender_node_id'] as String,
        senderName: json['sender_name'] as String,
        content: json['content'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        hopCount: json['hop_count'] as int? ?? 0,
        messageType: json['message_type'] as String?,
        metadata: json['metadata'] as Map<String, dynamic>?,
      );

  /// Check if this is an emergency message
  bool get isEmergency => messageType == 'sos' || messageType == 'emergency';
}

/// Mesh service interface
abstract class IMeshService {
  /// Stream of nearby nodes
  Stream<List<MeshNode>> get nearbyNodesStream;

  /// Stream of received messages
  Stream<MeshMessage> get messageStream;

  /// Current nearby nodes
  List<MeshNode> get nearbyNodes;

  /// Broadcast emergency message to mesh
  Future<bool> broadcastEmergencyMessage(String message);

  /// Send message to specific node
  Future<bool> sendDirectMessage(String nodeId, String message);

  /// Send channel message to all nodes
  Future<bool> sendChannelMessage(String channel, String message);

  /// Connect to mesh network
  Future<bool> connect();

  /// Disconnect from mesh network
  Future<void> disconnect();

  /// Check if connected to mesh
  bool get isConnected;

  /// Get local node information
  MeshNode? get localNode;
}

/// Meshtastic BLE service implementation
class MeshtasticBleService implements IMeshService {
  final StreamController<List<MeshNode>> _nodesController =
      StreamController<List<MeshNode>>.broadcast();
  final StreamController<MeshMessage> _messageController =
      StreamController<MeshMessage>.broadcast();

  final List<MeshNode> _nearbyNodes = [];
  MeshNode? _localNode;
  bool _isConnected = false;

  @override
  Stream<List<MeshNode>> get nearbyNodesStream => _nodesController.stream;

  @override
  Stream<MeshMessage> get messageStream => _messageController.stream;

  @override
  List<MeshNode> get nearbyNodes => List.unmodifiable(_nearbyNodes);

  @override
  bool get isConnected => _isConnected;

  @override
  MeshNode? get localNode => _localNode;

  @override
  Future<bool> connect() async {
    // Simulate connection delay
    await Future.delayed(const Duration(milliseconds: 500));
    
    _isConnected = true;
    _localNode = MeshNode(
      nodeId: 'LOCAL-NODE',
      nodeName: 'My Device',
      lastSeen: DateTime.now(),
      batteryLevel: 85,
    );
    
    // Simulate discovering nearby nodes
    _simulateNodeDiscovery();
    
    return true;
  }

  @override
  Future<void> disconnect() async {
    _isConnected = false;
    _nearbyNodes.clear();
    _localNode = null;
    _nodesController.add([]);
  }

  @override
  Future<bool> broadcastEmergencyMessage(String message) async {
    if (!_isConnected) return false;

    try {
      final packet = _createEmergencyPacket(message);
      
      // Simulate broadcast
      await Future.delayed(const Duration(milliseconds: 200));
      
      // Simulate mesh propagation
      _simulateMeshPropagation(packet);
      
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> sendDirectMessage(String nodeId, String message) async {
    if (!_isConnected) return false;

    try {
      final meshMessage = MeshMessage(
        messageId: _generateMessageId(),
        senderNodeId: _localNode?.nodeId ?? 'UNKNOWN',
        senderName: _localNode?.nodeName ?? 'Unknown',
        content: message,
        timestamp: DateTime.now(),
        messageType: 'direct',
      );

      // Simulate sending
      await Future.delayed(const Duration(milliseconds: 100));
      
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> sendChannelMessage(String channel, String message) async {
    if (!_isConnected) return false;

    try {
      final meshMessage = MeshMessage(
        messageId: _generateMessageId(),
        senderNodeId: _localNode?.nodeId ?? 'UNKNOWN',
        senderName: _localNode?.nodeName ?? 'Unknown',
        content: message,
        timestamp: DateTime.now(),
        messageType: 'channel',
        metadata: {'channel': channel},
      );

      // Simulate broadcast
      await Future.delayed(const Duration(milliseconds: 150));
      
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Create emergency packet
  Map<String, dynamic> _createEmergencyPacket(String message) {
    return {
      'type': 'sos',
      'sender_id': _localNode?.nodeId,
      'sender_name': _localNode?.nodeName,
      'timestamp': DateTime.now().toIso8601String(),
      'message': message,
      'hop_count': 0,
    };
  }

  /// Simulate mesh propagation
  void _simulateMeshPropagation(Map<String, dynamic> packet) {
    // In real implementation, this would handle multi-hop routing
    // For simulation, we just update hop count
    packet['hop_count'] = (packet['hop_count'] as int) + 1;
  }

  /// Simulate node discovery
  void _simulateNodeDiscovery() {
    // Simulate discovering some nearby nodes
    final simulatedNodes = [
      MeshNode(
        nodeId: 'NODE-001',
        nodeName: 'Community Hub',
        latitude: 37.7750,
        longitude: -122.4180,
        lastSeen: DateTime.now(),
        batteryLevel: 92,
        hopCount: 1,
      ),
      MeshNode(
        nodeId: 'NODE-002',
        nodeName: 'Emergency Station',
        latitude: 37.7748,
        longitude: -122.4200,
        lastSeen: DateTime.now(),
        batteryLevel: 78,
        hopCount: 2,
        riskTier: 'GREEN',
      ),
    ];

    _nearbyNodes.addAll(simulatedNodes);
    _nodesController.add(List.unmodifiable(_nearbyNodes));
  }

  /// Generate unique message ID
  String _generateMessageId() {
    return 'MSG-${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Dispose resources
  void dispose() {
    _nodesController.close();
    _messageController.close();
  }
}

/// Mock mesh service for testing
class MockMeshtasticService implements IMeshService {
  final StreamController<List<MeshNode>> _nodesController =
      StreamController<List<MeshNode>>.broadcast();
  final StreamController<MeshMessage> _messageController =
      StreamController<MeshMessage>.broadcast();

  final List<MeshNode> _nearbyNodes = [];
  final List<MeshMessage> _sentMessages = [];
  MeshNode? _localNode;
  bool _isConnected = false;
  bool _shouldConnect = true;

  @override
  Stream<List<MeshNode>> get nearbyNodesStream => _nodesController.stream;

  @override
  Stream<MeshMessage> get messageStream => _messageController.stream;

  @override
  List<MeshNode> get nearbyNodes => List.unmodifiable(_nearbyNodes);

  @override
  bool get isConnected => _isConnected;

  @override
  MeshNode? get localNode => _localNode;

  @override
  Future<bool> connect() async {
    if (!_shouldConnect) return false;

    await Future.delayed(const Duration(milliseconds: 100));
    
    _isConnected = true;
    _localNode = MeshNode(
      nodeId: 'MOCK-NODE',
      nodeName: 'Mock Device',
      lastSeen: DateTime.now(),
      batteryLevel: 100,
    );
    
    return true;
  }

  @override
  Future<void> disconnect() async {
    _isConnected = false;
    _nearbyNodes.clear();
    _localNode = null;
    _nodesController.add([]);
  }

  @override
  Future<bool> broadcastEmergencyMessage(String message) async {
    if (!_isConnected) return false;

    final meshMessage = MeshMessage(
      messageId: _generateMessageId(),
      senderNodeId: _localNode?.nodeId ?? 'UNKNOWN',
      senderName: _localNode?.nodeName ?? 'Unknown',
      content: message,
      timestamp: DateTime.now(),
      messageType: 'sos',
    );

    _sentMessages.add(meshMessage);
    return true;
  }

  @override
  Future<bool> sendDirectMessage(String nodeId, String message) async {
    if (!_isConnected) return false;

    final meshMessage = MeshMessage(
      messageId: _generateMessageId(),
      senderNodeId: _localNode?.nodeId ?? 'UNKNOWN',
      senderName: _localNode?.nodeName ?? 'Unknown',
      content: message,
      timestamp: DateTime.now(),
      messageType: 'direct',
      metadata: {'target_node': nodeId},
    );

    _sentMessages.add(meshMessage);
    return true;
  }

  @override
  Future<bool> sendChannelMessage(String channel, String message) async {
    if (!_isConnected) return false;

    final meshMessage = MeshMessage(
      messageId: _generateMessageId(),
      senderNodeId: _localNode?.nodeId ?? 'UNKNOWN',
      senderName: _localNode?.nodeName ?? 'Unknown',
      content: message,
      timestamp: DateTime.now(),
      messageType: 'channel',
      metadata: {'channel': channel},
    );

    _sentMessages.add(meshMessage);
    return true;
  }

  /// Add simulated node for testing
  void addSimulatedNode(MeshNode node) {
    _nearbyNodes.add(node);
    _nodesController.add(List.unmodifiable(_nearbyNodes));
  }

  /// Simulate received message
  void simulateReceivedMessage(MeshMessage message) {
    _messageController.add(message);
  }

  /// Set connection behavior for testing
  void setConnectionBehavior(bool shouldConnect) {
    _shouldConnect = shouldConnect;
  }

  /// Get sent messages for testing
  List<MeshMessage> get sentMessages => List.unmodifiable(_sentMessages);

  /// Clear sent messages for testing
  void clearSentMessages() {
    _sentMessages.clear();
  }

  /// Generate unique message ID
  String _generateMessageId() {
    return 'MOCK-MSG-${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Dispose resources
  void dispose() {
    _nodesController.close();
    _messageController.close();
  }
}

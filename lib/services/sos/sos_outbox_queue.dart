import 'dart:async';
import 'dart:convert';
import 'sos_escalation_service.dart';

/// Queued SOS message
class QueuedSosMessage {
  final String id;
  final SosPayload payload;
  final DateTime queuedAt;
  int retryCount;
  DateTime? lastRetryAt;

  QueuedSosMessage({
    required this.id,
    required this.payload,
    required this.queuedAt,
    this.retryCount = 0,
    this.lastRetryAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'payload': payload.toJson(),
        'queued_at': queuedAt.toIso8601String(),
        'retry_count': retryCount,
        'last_retry_at': lastRetryAt?.toIso8601String(),
      };

  factory QueuedSosMessage.fromJson(Map<String, dynamic> json) => QueuedSosMessage(
        id: json['id'] as String,
        payload: SosPayload.fromJson(json['payload'] as Map<String, dynamic>),
        queuedAt: DateTime.parse(json['queued_at'] as String),
        retryCount: json['retry_count'] as int,
        lastRetryAt: json['last_retry_at'] != null
            ? DateTime.parse(json['last_retry_at'] as String)
            : null,
      );
}

/// Outbox queue configuration
class OutboxQueueConfig {
  final int maxRetries;
  final Duration retryInterval;
  final Duration retryDelay;
  final int maxQueueSize;
  final String storagePath;

  const OutboxQueueConfig({
    this.maxRetries = 5,
    this.retryInterval = const Duration(minutes: 5),
    this.retryDelay = const Duration(seconds: 30),
    this.maxQueueSize = 50,
    this.storagePath = 'sos_outbox.json',
  });
}

/// Network connectivity monitor
abstract class ConnectivityMonitor {
  Stream<bool> get connectivityStream;
  Future<bool> get isConnected;
}

/// Persistent offline queue for SOS messages
class SosOutboxQueue {
  final OutboxQueueConfig _config;
  final ConnectivityMonitor _connectivityMonitor;
  final SmsService _smsService;

  final List<QueuedSosMessage> _queue = [];
  final StreamController<List<QueuedSosMessage>> _queueController =
      StreamController<List<QueuedSosMessage>>.broadcast();
  final StreamController<QueuedSosMessage> _messageController =
      StreamController<QueuedSosMessage>.broadcast();

  Timer? _retryTimer;
  StreamSubscription<bool>? _connectivitySubscription;
  bool _isProcessing = false;

  SosOutboxQueue({
    OutboxQueueConfig? config,
    required ConnectivityMonitor connectivityMonitor,
    required SmsService smsService,
  })  : _config = config ?? const OutboxQueueConfig(),
        _connectivityMonitor = connectivityMonitor,
        _smsService = smsService {
    _loadQueueFromStorage();
    _startConnectivityMonitoring();
  }

  /// Stream of queue state changes
  Stream<List<QueuedSosMessage>> get queueStream => _queueController.stream;

  /// Stream of individual message updates
  Stream<QueuedSosMessage> get messageStream => _messageController.stream;

  /// Current queue state
  List<QueuedSosMessage> get queue => List.unmodifiable(_queue);

  /// Queue size
  int get queueSize => _queue.length;

  /// Enqueue SOS payload for later retry
  Future<void> enqueuePayload(SosPayload payload) async {
    if (_queue.length >= _config.maxQueueSize) {
      // Remove oldest message if queue is full
      _removeOldestMessage();
    }

    final queuedMessage = QueuedSosMessage(
      id: _generateMessageId(),
      payload: payload,
      queuedAt: DateTime.now(),
    );

    _queue.add(queuedMessage);
    await _saveQueueToStorage();
    _notifyQueueUpdate();

    // Start retry timer if not already running
    _startRetryTimer();
  }

  /// Remove message from queue
  Future<void> removeMessage(String messageId) async {
    _queue.removeWhere((msg) => msg.id == messageId);
    await _saveQueueToStorage();
    _notifyQueueUpdate();
  }

  /// Clear all messages from queue
  Future<void> clearQueue() async {
    _queue.clear();
    await _saveQueueToStorage();
    _notifyQueueUpdate();
  }

  /// Manually trigger retry of queued messages
  Future<void> retryNow() async {
    if (_isProcessing) return;

    _isProcessing = true;
    await _processQueue();
    _isProcessing = false;
  }

  /// Process queued messages
  Future<void> _processQueue() async {
    if (_queue.isEmpty) return;

    final hasConnectivity = await _connectivityMonitor.isConnected;
    if (!hasConnectivity) return;

    final messagesToProcess = List<QueuedSosMessage>.from(_queue);
    
    for (final message in messagesToProcess) {
      if (message.retryCount >= _config.maxRetries) {
        // Max retries reached, remove from queue
        await removeMessage(message.id);
        continue;
      }

      final success = await _sendQueuedMessage(message);
      if (success) {
        // Message sent successfully, remove from queue
        await removeMessage(message.id);
      } else {
        // Retry failed, update retry count
        message.retryCount++;
        message.lastRetryAt = DateTime.now();
        await _saveQueueToStorage();
        _messageController.add(message);
      }
    }

    // Start retry timer if messages remain
    if (_queue.isNotEmpty) {
      _startRetryTimer();
    }
  }

  /// Send individual queued message
  Future<bool> _sendQueuedMessage(QueuedSosMessage message) async {
    try {
      final smsMessage = message.payload.toSmsMessage();
      var successCount = 0;

      for (final contact in message.payload.contacts) {
        try {
          final success = await _smsService.sendSms(contact.phoneNumber, smsMessage);
          if (success) successCount++;
        } catch (e) {
          // Continue with other contacts
          continue;
        }
      }

      return successCount > 0;
    } catch (e) {
      return false;
    }
  }

  /// Start connectivity monitoring
  void _startConnectivityMonitoring() {
    _connectivitySubscription = _connectivityMonitor.connectivityStream.listen(
      (isConnected) {
        if (isConnected && _queue.isNotEmpty) {
          // Connectivity restored, trigger retry after delay
          Future.delayed(_config.retryDelay, () => _processQueue());
        }
      },
    );
  }

  /// Start retry timer
  void _startRetryTimer() {
    _retryTimer?.cancel();
    _retryTimer = Timer.periodic(_config.retryInterval, (_) {
      if (!_isProcessing) {
        _processQueue();
      }
    });
  }

  /// Remove oldest message from queue
  Future<void> _removeOldestMessage() async {
    if (_queue.isEmpty) return;
    
    _queue.sort((a, b) => a.queuedAt.compareTo(b.queuedAt));
    final oldest = _queue.removeAt(0);
    await _saveQueueToStorage();
    _messageController.add(oldest);
  }

  /// Load queue from persistent storage (mock implementation)
  Future<void> _loadQueueFromStorage() async {
    // In production, this would load from actual file storage
    // For now, start with empty queue
    _queue.clear();
  }

  /// Save queue to persistent storage (mock implementation)
  Future<void> _saveQueueToStorage() async {
    // In production, this would save to actual file storage
    // For now, this is a no-op
  }

  /// Notify listeners of queue update
  void _notifyQueueUpdate() {
    _queueController.add(List.unmodifiable(_queue));
  }

  /// Generate unique message ID
  String _generateMessageId() {
    return 'QMSG-${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Get queue statistics
  Map<String, dynamic> getStatistics() {
    return {
      'queue_size': _queue.length,
      'max_queue_size': _config.maxQueueSize,
      'total_retries': _queue.fold(0, (sum, msg) => sum + msg.retryCount),
      'oldest_message_age': _queue.isEmpty
          ? null
          : DateTime.now().difference(_queue.first.queuedAt).inMinutes,
    };
  }

  /// Dispose resources
  void dispose() {
    _retryTimer?.cancel();
    _connectivitySubscription?.cancel();
    _queueController.close();
    _messageController.close();
  }
}

/// Mock connectivity monitor for testing
class MockConnectivityMonitor implements ConnectivityMonitor {
  bool _isConnected = true;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  MockConnectivityMonitor({bool initiallyConnected = true})
      : _isConnected = initiallyConnected {
    _controller.add(_isConnected);
  }

  @override
  Stream<bool> get connectivityStream => _controller.stream;

  @override
  Future<bool> get isConnected async => _isConnected;

  /// Set connectivity state for testing
  void setConnectivity(bool connected) {
    _isConnected = connected;
    _controller.add(_isConnected);
  }

  /// Dispose resources
  void dispose() {
    _controller.close();
  }
}

/// Mock file for testing (in-memory storage)
class MockFile {
  final Map<String, String> _storage = {};

  String readAsStringSync(String path) {
    return _storage[path] ?? '';
  }

  Future<void> writeAsString(String path, String content) async {
    _storage[path] = content;
  }

  Future<bool> exists(String path) async {
    return _storage.containsKey(path);
  }

  void clear() {
    _storage.clear();
  }
}
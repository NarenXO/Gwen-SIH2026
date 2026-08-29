import 'dart:async';
import '../../backend/risk_engine/risk_models.dart';

/// Reminder types
enum ReminderType {
  hydration,
  rest,
  medication,
  baseline_calibration,
  custom,
}

/// Reminder priority levels
enum ReminderPriority {
  low,
  medium,
  high,
  urgent,
}

/// Gwen reminder with voice and notification support
class GwenReminder {
  final String id;
  final ReminderType type;
  final String title;
  final String message;
  final String? voiceMessage;
  final ReminderPriority priority;
  final DateTime scheduledTime;
  final bool isRecurring;
  final Duration? recurrenceInterval;
  final bool isActive;
  final DateTime? completedAt;
  final Map<String, dynamic>? metadata;

  GwenReminder({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    this.voiceMessage,
    required this.priority,
    required this.scheduledTime,
    this.isRecurring = false,
    this.recurrenceInterval,
    this.isActive = true,
    this.completedAt,
    this.metadata,
  });

  bool get isCompleted => completedAt != null;
  bool get isOverdue => DateTime.now().isAfter(scheduledTime) && !isCompleted;
  bool get isDue => !isCompleted && DateTime.now().isAfter(scheduledTime);

  GwenReminder copyWith({
    String? id,
    ReminderType? type,
    String? title,
    String? message,
    String? voiceMessage,
    ReminderPriority? priority,
    DateTime? scheduledTime,
    bool? isRecurring,
    Duration? recurrenceInterval,
    bool? isActive,
    DateTime? completedAt,
    Map<String, dynamic>? metadata,
  }) {
    return GwenReminder(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      voiceMessage: voiceMessage ?? this.voiceMessage,
      priority: priority ?? this.priority,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      isRecurring: isRecurring ?? this.isRecurring,
      recurrenceInterval: recurrenceInterval ?? this.recurrenceInterval,
      isActive: isActive ?? this.isActive,
      completedAt: completedAt ?? this.completedAt,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'message': message,
        'voice_message': voiceMessage,
        'priority': priority.name,
        'scheduled_time': scheduledTime.toIso8601String(),
        'is_recurring': isRecurring,
        'recurrence_interval': recurrenceInterval?.inMilliseconds,
        'is_active': isActive,
        'completed_at': completedAt?.toIso8601String(),
        'metadata': metadata,
      };

  factory GwenReminder.fromJson(Map<String, dynamic> json) => GwenReminder(
        id: json['id'] as String,
        type: ReminderType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => ReminderType.custom,
        ),
        title: json['title'] as String,
        message: json['message'] as String,
        voiceMessage: json['voice_message'] as String?,
        priority: ReminderPriority.values.firstWhere(
          (e) => e.name == json['priority'],
          orElse: () => ReminderPriority.medium,
        ),
        scheduledTime: DateTime.parse(json['scheduled_time'] as String),
        isRecurring: json['is_recurring'] as bool? ?? false,
        recurrenceInterval: json['recurrence_interval'] != null
            ? Duration(milliseconds: json['recurrence_interval'] as int)
            : null,
        isActive: json['is_active'] as bool? ?? true,
        completedAt: json['completed_at'] != null
            ? DateTime.parse(json['completed_at'] as String)
            : null,
        metadata: json['metadata'] as Map<String, dynamic>?,
      );
}

/// Local notification service abstraction
abstract class LocalNotificationService {
  Future<bool> showNotification(String title, String message, {String? payload});
  Future<bool> scheduleNotification(String title, String message, DateTime scheduledTime, {String? payload});
  Future<void> cancelNotification(String notificationId);
  Future<void> cancelAllNotifications();
}

/// Voice output service abstraction
abstract class VoiceOutputService {
  Future<bool> speak(String message);
  Future<void> stop();
  bool get isSpeaking;
}

/// Reminder service with dynamic priority scheduling
class ReminderService {
  final LocalNotificationService _notificationService;
  final VoiceOutputService _voiceService;

  final List<GwenReminder> _reminders = [];
  final StreamController<List<GwenReminder>> _remindersController =
      StreamController<List<GwenReminder>>.broadcast();
  final StreamController<GwenReminder> _reminderTriggeredController =
      StreamController<GwenReminder>.broadcast();

  Timer? _schedulerTimer;
  RiskTier _currentRiskTier = RiskTier.green;
  bool _isSosActive = false;

  ReminderService({
    required LocalNotificationService notificationService,
    required VoiceOutputService voiceService,
  })  : _notificationService = notificationService,
        _voiceService = voiceService {
    _startScheduler();
  }

  /// Stream of all reminders
  Stream<List<GwenReminder>> get remindersStream => _remindersController.stream;

  /// Stream of triggered reminders
  Stream<GwenReminder> get reminderTriggeredStream => _reminderTriggeredController.stream;

  /// Current reminders
  List<GwenReminder> get reminders => List.unmodifiable(_reminders);

  /// Current risk tier for priority adjustment
  RiskTier get currentRiskTier => _currentRiskTier;

  /// Set current risk tier
  void setRiskTier(RiskTier tier) {
    _currentRiskTier = tier;
    _adjustReminderPriorities();
  }

  /// Set SOS active state
  void setSosActive(bool isActive) {
    _isSosActive = isActive;
    if (isActive) {
      _silenceNonUrgentReminders();
    }
  }

  /// Add a new reminder
  Future<void> addReminder(GwenReminder reminder) async {
    _reminders.add(reminder);
    _remindersController.add(List.unmodifiable(_reminders));

    // Schedule notification if not completed
    if (!reminder.isCompleted && reminder.isActive) {
      await _scheduleReminderNotification(reminder);
    }
  }

  /// Update existing reminder
  Future<void> updateReminder(GwenReminder reminder) async {
    final index = _reminders.indexWhere((r) => r.id == reminder.id);
    if (index != -1) {
      _reminders[index] = reminder;
      _remindersController.add(List.unmodifiable(_reminders));

      // Reschedule notification
      if (!reminder.isCompleted && reminder.isActive) {
        await _scheduleReminderNotification(reminder);
      }
    }
  }

  /// Remove reminder
  Future<void> removeReminder(String reminderId) async {
    final reminder = _reminders.firstWhere(
      (r) => r.id == reminderId,
      orElse: () => throw Exception('Reminder not found'),
    );

    _reminders.remove(reminder);
    _remindersController.add(List.unmodifiable(_reminders));

    // Cancel notification
    await _notificationService.cancelNotification(reminderId);
  }

  /// Complete reminder
  Future<void> completeReminder(String reminderId) async {
    final index = _reminders.indexWhere((r) => r.id == reminderId);
    if (index != -1) {
      final reminder = _reminders[index];
      final completedReminder = reminder.copyWith(
        completedAt: DateTime.now(),
      );

      _reminders[index] = completedReminder;
      _remindersController.add(List.unmodifiable(_reminders));

      // Cancel notification
      await _notificationService.cancelNotification(reminderId);

      // Handle recurring reminders
      if (reminder.isRecurring && reminder.recurrenceInterval != null) {
        final nextReminder = reminder.copyWith(
          scheduledTime: reminder.scheduledTime.add(reminder.recurrenceInterval!),
          completedAt: null,
        );
        await addReminder(nextReminder);
      }
    }
  }

  /// Get due reminders
  List<GwenReminder> getDueReminders() {
    return _reminders.where((r) => r.isDue && r.isActive).toList();
  }

  /// Get overdue reminders
  List<GwenReminder> getOverdueReminders() {
    return _reminders.where((r) => r.isOverdue && r.isActive).toList();
  }

  /// Get reminders by type
  List<GwenReminder> getRemindersByType(ReminderType type) {
    return _reminders.where((r) => r.type == type).toList();
  }

  /// Create hydration reminder based on risk tier
  GwenReminder createHydrationReminder({Duration delay = const Duration(minutes: 30)}) {
    final priority = _getHydrationPriority();
    final messages = _getHydrationMessage(priority);

    return GwenReminder(
      id: 'hydration-${DateTime.now().millisecondsSinceEpoch}',
      type: ReminderType.hydration,
      title: 'Hydration Reminder',
      message: messages['message'] as String,
      voiceMessage: messages['voiceMessage'] as String,
      priority: priority,
      scheduledTime: DateTime.now().add(delay),
      isRecurring: true,
      recurrenceInterval: const Duration(hours: 1),
      metadata: {'auto_generated': true},
    );
  }

  /// Create rest reminder based on heart rate
  GwenReminder createRestReminder({int heartRate = 0, Duration delay = const Duration(minutes: 5)}) {
    final priority = _getRestPriority(heartRate);
    final messages = _getRestMessage(priority, heartRate);

    return GwenReminder(
      id: 'rest-${DateTime.now().millisecondsSinceEpoch}',
      type: ReminderType.rest,
      title: 'Rest Break',
      message: messages['message'] as String,
      voiceMessage: messages['voiceMessage'] as String,
      priority: priority,
      scheduledTime: DateTime.now().add(delay),
      metadata: {'heart_rate': heartRate, 'auto_generated': true},
    );
  }

  /// Create medication reminder
  GwenReminder createMedicationReminder({
    required String medicationName,
    required DateTime scheduledTime,
    String? dosage,
  }) {
    return GwenReminder(
      id: 'medication-${DateTime.now().millisecondsSinceEpoch}',
      type: ReminderType.medication,
      title: 'Medication Reminder',
      message: 'Time to take your $medicationName${dosage != null ? " ($dosage)" : ""}.',
      voiceMessage: 'It\'s time for your $medicationName.',
      priority: ReminderPriority.high,
      scheduledTime: scheduledTime,
      isRecurring: true,
      recurrenceInterval: const Duration(hours: 24),
      metadata: {'medication_name': medicationName, 'dosage': dosage},
    );
  }

  /// Create baseline calibration reminder
  GwenReminder createBaselineCalibrationReminder({Duration delay = const Duration(minutes: 2)}) {
    return GwenReminder(
      id: 'baseline-${DateTime.now().millisecondsSinceEpoch}',
      type: ReminderType.baseline_calibration,
      title: 'Baseline Calibration',
      message: 'Please sit still for 2 minutes to calibrate your resting baseline.',
      voiceMessage: 'Please sit still for 2 minutes to calibrate your resting baseline.',
      priority: ReminderPriority.medium,
      scheduledTime: DateTime.now().add(delay),
      metadata: {'auto_generated': true},
    );
  }

  /// Start reminder scheduler
  void _startScheduler() {
    _schedulerTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkAndTriggerReminders();
    });
  }

  /// Check and trigger due reminders
  Future<void> _checkAndTriggerReminders() async {
    if (_isSosActive) return; // Don't trigger during SOS

    final dueReminders = getDueReminders();
    for (final reminder in dueReminders) {
      // Check if reminder should be silenced based on risk tier
      if (_shouldSilenceReminder(reminder)) {
        continue;
      }

      // Trigger reminder
      await _triggerReminder(reminder);
    }
  }

  /// Trigger individual reminder
  Future<void> _triggerReminder(GwenReminder reminder) async {
    // Show notification
    await _notificationService.showNotification(
      reminder.title,
      reminder.message,
      payload: reminder.id,
    );

    // Speak voice message if available
    if (reminder.voiceMessage != null) {
      await _voiceService.speak(reminder.voiceMessage!);
    }

    // Emit triggered event
    _reminderTriggeredController.add(reminder);

    // Mark as completed if not recurring
    if (!reminder.isRecurring) {
      await completeReminder(reminder.id);
    }
  }

  /// Schedule notification for reminder
  Future<void> _scheduleReminderNotification(GwenReminder reminder) async {
    await _notificationService.scheduleNotification(
      reminder.title,
      reminder.message,
      reminder.scheduledTime,
      payload: reminder.id,
    );
  }

  /// Adjust reminder priorities based on risk tier
  void _adjustReminderPriorities() {
    for (int i = 0; i < _reminders.length; i++) {
      final reminder = _reminders[i];
      final adjustedPriority = _getAdjustedPriority(reminder);
      
      if (reminder.priority != adjustedPriority) {
        _reminders[i] = reminder.copyWith(priority: adjustedPriority);
      }
    }
    
    _remindersController.add(List.unmodifiable(_reminders));
  }

  /// Get adjusted priority based on risk tier
  ReminderPriority _getAdjustedPriority(GwenReminder reminder) {
    switch (_currentRiskTier) {
      case RiskTier.red:
        // During RED, only urgent reminders should trigger
        return reminder.priority == ReminderPriority.urgent
            ? ReminderPriority.urgent
            : ReminderPriority.low;
      case RiskTier.amber:
        // During AMBER, elevate high to urgent
        return reminder.priority == ReminderPriority.high
            ? ReminderPriority.urgent
            : reminder.priority;
      case RiskTier.green:
        // Normal priority during GREEN
        return reminder.priority;
    }
  }

  /// Check if reminder should be silenced
  bool _shouldSilenceReminder(GwenReminder reminder) {
    if (_isSosActive) {
      return reminder.priority != ReminderPriority.urgent;
    }

    if (_currentRiskTier == RiskTier.red) {
      return reminder.priority != ReminderPriority.urgent;
    }

    return false;
  }

  /// Silence non-urgent reminders during SOS
  void _silenceNonUrgentReminders() {
    for (int i = 0; i < _reminders.length; i++) {
      if (_reminders[i].priority != ReminderPriority.urgent) {
        _reminders[i] = _reminders[i].copyWith(isActive: false);
      }
    }
    _remindersController.add(List.unmodifiable(_reminders));
  }

  /// Get hydration priority based on risk tier
  ReminderPriority _getHydrationPriority() {
    switch (_currentRiskTier) {
      case RiskTier.red:
        return ReminderPriority.urgent;
      case RiskTier.amber:
        return ReminderPriority.high;
      case RiskTier.green:
        return ReminderPriority.medium;
    }
  }

  /// Get hydration message based on priority
  (String, String) _getHydrationMessage(ReminderPriority priority) {
    switch (priority) {
      case ReminderPriority.urgent:
        return (
          'Critical: Drink water immediately to prevent dehydration.',
          'Critical. Please drink water immediately.'
        );
      case ReminderPriority.high:
        return (
          'High heat detected. Please drink 500ml water now.',
          'High heat detected. Please drink 500ml water now.'
        );
      case ReminderPriority.medium:
        return (
          'Time to hydrate. Drink some water to stay healthy.',
          'Time to hydrate. Drink some water.'
        );
      case ReminderPriority.low:
        return (
          'Hydration reminder: Stay healthy, drink water.',
          'Stay healthy, drink water.'
        );
    }
  }

  /// Get rest priority based on heart rate
  ReminderPriority _getRestPriority(int heartRate) {
    if (heartRate > 120) {
      return ReminderPriority.urgent;
    } else if (heartRate > 100) {
      return ReminderPriority.high;
    } else if (heartRate > 85) {
      return ReminderPriority.medium;
    }
    return ReminderPriority.low;
  }

  /// Get rest message based on priority and heart rate
  (String, String) _getRestMessage(ReminderPriority priority, int heartRate) {
    switch (priority) {
      case ReminderPriority.urgent:
        return (
          'Emergency: Your heart rate is critically elevated ($heartRate BPM). Stop and rest immediately.',
          'Emergency. Your heart rate is critically elevated. Stop and rest immediately.'
        );
      case ReminderPriority.high:
        return (
          'Elevated heart rate detected ($heartRate BPM). Take a 5-minute break to recover.',
          'Elevated heart rate detected. Take a 5-minute break.'
        );
      case ReminderPriority.medium:
        return (
          'Your heart rate is slightly elevated ($heartRate BPM). Consider taking a short break.',
          'Your heart rate is slightly elevated. Consider taking a short break.'
        );
      case ReminderPriority.low:
        return (
          'Time for a brief rest break to maintain your health.',
          'Time for a brief rest break.'
        );
    }
  }

  /// Clear all reminders
  Future<void> clearAllReminders() async {
    await _notificationService.cancelAllNotifications();
    _reminders.clear();
    _remindersController.add(List.unmodifiable(_reminders));
  }

  /// Dispose resources
  void dispose() {
    _schedulerTimer?.cancel();
    _remindersController.close();
    _reminderTriggeredController.close();
  }
}

/// Mock notification service for testing
class MockNotificationService implements LocalNotificationService {
  final List<Map<String, dynamic>> shownNotifications = [];
  final List<Map<String, dynamic>> scheduledNotifications = [];
  final Set<String> cancelledNotifications = {};

  @override
  Future<bool> showNotification(String title, String message, {String? payload}) async {
    shownNotifications.add({
      'title': title,
      'message': message,
      'payload': payload,
      'timestamp': DateTime.now().toIso8601String(),
    });
    return true;
  }

  @override
  Future<bool> scheduleNotification(String title, String message, DateTime scheduledTime, {String? payload}) async {
    scheduledNotifications.add({
      'title': title,
      'message': message,
      'scheduled_time': scheduledTime.toIso8601String(),
      'payload': payload,
    });
    return true;
  }

  @override
  Future<void> cancelNotification(String notificationId) async {
    cancelledNotifications.add(notificationId);
  }

  @override
  Future<void> cancelAllNotifications() async {
    cancelledNotifications.clear();
    scheduledNotifications.clear();
  }

  /// Clear notification history for testing
  void clear() {
    shownNotifications.clear();
    scheduledNotifications.clear();
    cancelledNotifications.clear();
  }
}

/// Mock voice service for testing
class MockVoiceService implements VoiceOutputService {
  final List<String> spokenMessages = [];
  bool _isSpeaking = false;

  @override
  Future<bool> speak(String message) async {
    _isSpeaking = true;
    spokenMessages.add(message);
    await Future.delayed(const Duration(milliseconds: 100));
    _isSpeaking = false;
    return true;
  }

  @override
  Future<void> stop() async {
    _isSpeaking = false;
  }

  @override
  bool get isSpeaking => _isSpeaking;

  /// Clear spoken messages for testing
  void clear() {
    spokenMessages.clear();
  }
}

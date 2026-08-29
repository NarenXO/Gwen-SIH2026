import '../../backend/risk_engine/risk_models.dart';

/// Voice assistant operational modes
enum VoiceMode {
  /// Offline processing using Qwen (default)
  qwenOffline,
  
  /// Online processing using Grok (opt-in only)
  grokOnline,
}

/// Current phase of voice assistant interaction
enum VoicePhase {
  /// Assistant is idle, waiting for user input
  idle,
  
  /// Actively listening to user speech
  listening,
  
  /// Processing intent and generating response
  thinking,
  
  /// Speaking response to user
  speaking,
  
  /// Error state (e.g., microphone permission denied)
  error,
}

/// Voice intent categories for action routing
enum VoiceIntent {
  /// User wants to check current health status
  checkStatus,
  
  /// User wants explanation of current risk level
  explainRisk,
  
  /// User requesting hydration reminder
  hydrateReminder,
  
  /// User requesting emergency SOS activation
  startSos,
  
  /// User requesting SOS cancellation
  cancelSos,
  
  /// User wants to open community screen
  openCommunity,
  
  /// User wants to open devices screen
  openDevices,
  
  /// Intent could not be determined
  unknown,
}

/// User voice request data
class VoiceRequest {
  final String transcript;
  final DateTime timestamp;
  final String locale;

  VoiceRequest({
    required this.transcript,
    required this.timestamp,
    this.locale = 'en',
  });

  Map<String, dynamic> toJson() => {
        'transcript': transcript,
        'timestamp': timestamp.toIso8601String(),
        'locale': locale,
      };

  factory VoiceRequest.fromJson(Map<String, dynamic> json) => VoiceRequest(
        transcript: json['transcript'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        locale: json['locale'] as String? ?? 'en',
      );
}

/// Voice response data
class VoiceResponse {
  final String replyText;
  final VoiceIntent intent;
  final String gwenMood;
  final VoiceMode modeUsed;
  final bool isOffline;
  final DateTime timestamp;

  VoiceResponse({
    required this.replyText,
    required this.intent,
    required this.gwenMood,
    required this.modeUsed,
    required this.isOffline,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'reply_text': replyText,
        'intent': intent.name,
        'gwen_mood': gwenMood,
        'mode_used': modeUsed.name,
        'is_offline': isOffline,
        'timestamp': timestamp.toIso8601String(),
      };

  factory VoiceResponse.fromJson(Map<String, dynamic> json) => VoiceResponse(
        replyText: json['reply_text'] as String,
        intent: VoiceIntent.values.firstWhere(
          (e) => e.name == json['intent'],
          orElse: () => VoiceIntent.unknown,
        ),
        gwenMood: json['gwen_mood'] as String,
        modeUsed: VoiceMode.values.firstWhere(
          (e) => e.name == json['mode_used'],
          orElse: () => VoiceMode.qwenOffline,
        ),
        isOffline: json['is_offline'] as bool,
        timestamp: DateTime.parse(json['timestamp'] as String),
      );
}

/// Summarized risk information for LLM consumption
/// intentionally excludes raw vitals for privacy
class RiskSummaryForLlm {
  final RiskTier tier;
  final PrimaryRisk primaryRisk;
  final String guidanceText;
  final BaselineStatus baselineStatus;
  final String mood;

  RiskSummaryForLlm({
    required this.tier,
    required this.primaryRisk,
    required this.guidanceText,
    required this.baselineStatus,
    required this.mood,
  });

  /// Create from RiskAssessmentOutput, excluding raw vitals
  factory RiskSummaryForLlm.fromRiskAssessment(RiskAssessmentOutput assessment) {
    return RiskSummaryForLlm(
      tier: assessment.tier,
      primaryRisk: assessment.primaryRisk,
      guidanceText: assessment.guidanceText,
      baselineStatus: assessment.baselineStatus,
      mood: assessment.gwenMood,
    );
  }

  Map<String, dynamic> toJson() => {
        'tier': tier.name.toUpperCase(),
        'primary_risk': _formatPrimaryRisk(primaryRisk),
        'guidance_text': guidanceText,
        'baseline_status': baselineStatus.name,
        'mood': mood,
      };

  static String _formatPrimaryRisk(PrimaryRisk risk) {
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

  /// Human-readable summary for LLM context
  String toReadableSummary() {
    final tierText = tier.name.toUpperCase();
    final riskText = _formatPrimaryRisk(primaryRisk);
    final baselineText = baselineStatus.name;
    
    return 'Current Status: $tierText tier, $riskText risk. '
           'Guidance: $guidanceText. '
           'Baseline status: $baselineText. '
           'Current mood: $mood.';
  }

  @override
  String toString() => toReadableSummary();
}

/// Optional LLM backend interface for future on-device LLM integration
abstract class LlmBackend {
  /// Generate response from prompt
  Future<String> generateResponse(String prompt);
  
  /// Check if backend is available
  bool get isAvailable;
  
  /// Backend name identifier
  String get backendName;
}

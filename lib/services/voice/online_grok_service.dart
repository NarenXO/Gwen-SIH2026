import 'dart:async';
import 'voice_models.dart';
import 'voice_guardrails.dart';
import 'offline_qwen_service.dart';

/// Online voice responder service using Grok API
class OnlineGrokService {
  final String? _apiKey;
  final bool _isEnabled;
  final Duration _timeout;
  final OfflineQwenService _fallbackService;

  OnlineGrokService({
    String? apiKey,
    bool isEnabled = false,
    Duration timeout = const Duration(seconds: 10),
    required OfflineQwenService fallbackService,
  })  : _apiKey = apiKey,
        _isEnabled = isEnabled && apiKey != null && apiKey.isNotEmpty,
        _timeout = timeout,
        _fallbackService = fallbackService;

  /// Generate response using Grok API with automatic fallback
  Future<VoiceResponse> generateResponse({
    required VoiceRequest request,
    required RiskSummaryForLlm riskSummary,
    required VoiceIntent intent,
  }) async {
    // Check if service is enabled
    if (!_isEnabled) {
      return await _fallback(request, riskSummary, intent, 'Grok service is disabled');
    }

    // Validate no raw vitals in payload
    try {
      VoiceGuardrails.assertNoRawVitals({
        'transcript': request.transcript,
        'risk_summary': riskSummary.toJson(),
        'intent': intent.name,
      });
    } catch (e) {
      return await _fallback(request, riskSummary, intent, 'Security validation failed: $e');
    }

    try {
      // Attempt online generation with timeout
      final response = await _generateWithTimeout(request, riskSummary, intent);
      return response;
    } on TimeoutException {
      return await _fallback(request, riskSummary, intent, 'Grok request timed out');
    } catch (e) {
      return await _fallback(request, riskSummary, intent, 'Grok request failed: $e');
    }
  }

  /// Generate response with timeout protection
  Future<VoiceResponse> _generateWithTimeout(
    VoiceRequest request,
    RiskSummaryForLlm riskSummary,
    VoiceIntent intent,
  ) async {
    return _makeApiCall(request, riskSummary, intent).timeout(_timeout);
  }

  /// Fallback to offline service
  Future<VoiceResponse> _fallback(
    VoiceRequest request,
    RiskSummaryForLlm riskSummary,
    VoiceIntent intent,
    String reason,
  ) async {
    // Use offline service as fallback
    final offlineResponse = await _fallbackService.generateResponse(
      request: request,
      riskSummary: riskSummary,
      intent: intent,
    );

    // Return modified response indicating fallback occurred
    return VoiceResponse(
      replyText: offlineResponse.replyText,
      intent: offlineResponse.intent,
      gwenMood: offlineResponse.gwenMood,
      modeUsed: VoiceMode.qwenOffline, // Always show as offline when fallback occurs
      isOffline: true,
    );
  }

  /// Build API request payload (only safe data)
  Map<String, dynamic> _buildApiPayload(
    VoiceRequest request,
    RiskSummaryForLlm riskSummary,
    VoiceIntent intent,
  ) {
    return {
      'model': 'grok-beta',
      'messages': [
        {
          'role': 'system',
          'content': _buildSystemPrompt(riskSummary),
        },
        {
          'role': 'user',
          'content': request.transcript,
        },
      ],
      'intent': intent.name,
      'temperature': 0.7,
      'max_tokens': 150,
    };
  }

  /// Build system prompt with safe risk summary only
  String _buildSystemPrompt(RiskSummaryForLlm riskSummary) {
    return '''You are GWEN, a helpful health assistant. Current situation: ${riskSummary.toReadableSummary()}
Provide brief, supportive responses in 1-2 sentences. Focus on wellness guidance, never medical diagnosis. 
You are helping someone monitor their health status safely.''';
  }

  /// Make actual API call (mock implementation for now)
  Future<VoiceResponse> _makeApiCall(
    VoiceRequest request,
    RiskSummaryForLlm riskSummary,
    VoiceIntent intent,
  ) async {
    // In production, this would make actual HTTP call to Grok API
    // For now, we use mock implementation
    return _mockApiCall(request, riskSummary, intent);
  }

  /// Mock API call for testing when no real API key is present
  Future<VoiceResponse> _mockApiCall(
    VoiceRequest request,
    RiskSummaryForLlm riskSummary,
    VoiceIntent intent,
  ) async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 500));

    // Generate mock response based on intent
    final replyText = _getMockReply(intent, riskSummary, request.locale);
    
    return VoiceResponse(
      replyText: replyText,
      intent: intent,
      gwenMood: _getMoodForIntent(intent, riskSummary),
      modeUsed: VoiceMode.grokOnline,
      isOffline: false,
    );
  }

  /// Get mock reply for testing
  String _getMockReply(VoiceIntent intent, RiskSummaryForLlm riskSummary, String locale) {
    final tier = riskSummary.tier.name.toUpperCase();
    final guidance = riskSummary.guidanceText;

    switch (intent) {
      case VoiceIntent.checkStatus:
        if (locale == 'hi') {
          return 'आपकी स्थिति $tier है। $guidance';
        }
        return 'Your status is $tier. $guidance';
      
      case VoiceIntent.explainRisk:
        if (locale == 'hi') {
          return '$tier स्तर की वजह से सावधान रहें। $guidance';
        }
        return 'Stay alert due to $tier level. $guidance';
      
      case VoiceIntent.hydrateReminder:
        if (locale == 'hi') {
          return 'पानी पीना याद रखें।';
        }
        return 'Remember to stay hydrated.';
      
      case VoiceIntent.startSos:
        if (locale == 'hi') {
          return 'आपातकालीन सहायता तैयार है।';
        }
        return 'Emergency assistance is ready.';
      
      case VoiceIntent.cancelSos:
        if (locale == 'hi') {
          return 'आपातकालीन रद्द कर दिया गया।';
        }
        return 'Emergency cancelled.';
      
      case VoiceIntent.openCommunity:
        if (locale == 'hi') {
          return 'कम्युनिटी खोल रहा हूँ।';
        }
        return 'Opening community.';
      
      case VoiceIntent.openDevices:
        if (locale == 'hi') {
          return 'डिवाइस खोल रहा हूँ।';
        }
        return 'Opening devices.';
      
      case VoiceIntent.unknown:
        if (locale == 'hi') {
          return 'मुझे समझ नहीं आया।';
        }
        return 'I didn\'t understand that.';
    }
  }

  /// Get appropriate mood for intent
  String _getMoodForIntent(VoiceIntent intent, RiskSummaryForLlm riskSummary) {
    switch (intent) {
      case VoiceIntent.checkStatus:
      case VoiceIntent.explainRisk:
        if (riskSummary.tier.name == 'RED') {
          return 'worried';
        } else if (riskSummary.tier.name == 'AMBER') {
          return 'curious';
        }
        return 'calm';
      
      case VoiceIntent.hydrateReminder:
        return 'hydrating';
      
      case VoiceIntent.startSos:
        return 'alert';
      
      case VoiceIntent.cancelSos:
        return 'calm';
      
      case VoiceIntent.openCommunity:
        return 'happy';
      
      case VoiceIntent.openDevices:
        return 'focused';
      
      case VoiceIntent.unknown:
        return 'curious';
    }
  }

  /// Check if service is enabled and has valid API key
  bool get isEnabled => _isEnabled;

  /// Check if API key is configured
  bool get hasApiKey => _apiKey != null && _apiKey!.isNotEmpty;

  /// Get timeout duration
  Duration get timeout => _timeout;
}

/// Test-specific implementation with controlled behavior
class TestOnlineGrokService extends OnlineGrokService {
  final bool _shouldFail;
  final bool _shouldTimeout;
  final String? _mockResponse;

  TestOnlineGrokService({
    String? apiKey = 'test-key',
    bool isEnabled = true,
    Duration timeout = const Duration(seconds: 10),
    required OfflineQwenService fallbackService,
    bool shouldFail = false,
    bool shouldTimeout = false,
    String? mockResponse,
  })  : _shouldFail = shouldFail,
        _shouldTimeout = shouldTimeout,
        _mockResponse = mockResponse,
        super(
          apiKey: apiKey,
          isEnabled: isEnabled,
          timeout: timeout,
          fallbackService: fallbackService,
        );

  @override
  Future<VoiceResponse> _mockApiCall(
    VoiceRequest request,
    RiskSummaryForLlm riskSummary,
    VoiceIntent intent,
  ) async {
    if (_shouldTimeout) {
      await Future.delayed(const Duration(seconds: 15));
      throw TimeoutException('Mock timeout');
    }

    if (_shouldFail) {
      throw Exception('Mock API failure');
    }

    if (_mockResponse != null) {
      return VoiceResponse(
        replyText: _mockResponse!,
        intent: intent,
        gwenMood: _getMoodForIntent(intent, riskSummary),
        modeUsed: VoiceMode.grokOnline,
        isOffline: false,
      );
    }

    return super._mockApiCall(request, riskSummary, intent);
  }
}

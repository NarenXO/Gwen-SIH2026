import 'voice_models.dart';

/// Offline voice responder service using Qwen-style template engine
class OfflineQwenService {
  final LlmBackend? _llmBackend;
  final bool _useRealLlm;

  OfflineQwenService({LlmBackend? llmBackend})
      : _llmBackend = llmBackend,
        _useRealLlm = llmBackend != null && llmBackend.isAvailable;

  /// Generate response using template engine or real LLM backend
  Future<VoiceResponse> generateResponse({
    required VoiceRequest request,
    required RiskSummaryForLlm riskSummary,
    required VoiceIntent intent,
  }) async {
    // Use real LLM backend if available
    if (_useRealLlm && _llmBackend != null) {
      try {
        final prompt = _buildPrompt(request.transcript, riskSummary, intent);
        final reply = await _llmBackend!.generateResponse(prompt);
        return _buildResponse(reply, intent, riskSummary);
      } catch (e) {
        // Fallback to template engine if LLM fails
        return _generateTemplateResponse(request, riskSummary, intent);
      }
    }

    // Use deterministic template engine
    return _generateTemplateResponse(request, riskSummary, intent);
  }

  /// Generate response using deterministic template engine
  VoiceResponse _generateTemplateResponse(
    VoiceRequest request,
    RiskSummaryForLlm riskSummary,
    VoiceIntent intent,
  ) {
    final replyText = _getTemplateReply(intent, riskSummary, request.locale);
    return _buildResponse(replyText, intent, riskSummary);
  }

  /// Build response object
  VoiceResponse _buildResponse(String replyText, VoiceIntent intent, RiskSummaryForLlm riskSummary) {
    return VoiceResponse(
      replyText: replyText,
      intent: intent,
      gwenMood: _getMoodForIntent(intent, riskSummary),
      modeUsed: VoiceMode.qwenOffline,
      isOffline: true,
    );
  }

  /// Build prompt for real LLM backend
  String _buildPrompt(String transcript, RiskSummaryForLlm riskSummary, VoiceIntent intent) {
    return '''You are GWEN, a helpful health assistant. Current situation: ${riskSummary.toReadableSummary()}
User said: "$transcript"
Detected intent: ${intent.name}
Provide a brief, supportive response in 1-2 sentences. Focus on guidance and wellness, not medical diagnosis.''';
  }

  /// Get template-based reply based on intent and risk summary
  String _getTemplateReply(VoiceIntent intent, RiskSummaryForLlm riskSummary, String locale) {
    final tier = riskSummary.tier.name.toUpperCase();
    final primaryRisk = _formatPrimaryRisk(riskSummary.primaryRisk);
    final guidance = riskSummary.guidanceText;

    switch (intent) {
      case VoiceIntent.checkStatus:
        return _getStatusReply(tier, primaryRisk, guidance, locale);
      
      case VoiceIntent.explainRisk:
        return _getRiskExplanationReply(tier, primaryRisk, guidance, locale);
      
      case VoiceIntent.hydrateReminder:
        return _getHydrationReply(tier, locale);
      
      case VoiceIntent.startSos:
        return _getSosReply(locale);
      
      case VoiceIntent.cancelSos:
        return _getCancelSosReply(locale);
      
      case VoiceIntent.openCommunity:
        return _getCommunityReply(locale);
      
      case VoiceIntent.openDevices:
        return _getDevicesReply(locale);
      
      case VoiceIntent.unknown:
        return _getUnknownReply(locale);
    }
  }

  /// Status check replies
  String _getStatusReply(String tier, String primaryRisk, String guidance, String locale) {
    if (locale == 'hi') {
      if (tier == 'GREEN') {
        return 'आपकी सेहत ठीक है। $guidance';
      } else if (tier == 'AMBER') {
        return 'सावधान रहें। $primaryRisk का खतरा है। $guidance';
      } else {
        return 'तुरंत सावधानी बरतें। $guidance';
      }
    }

    if (tier == 'GREEN') {
      return 'Your vitals are stable. $guidance';
    } else if (tier == 'AMBER') {
      return 'Stay alert. Monitoring $primaryRisk. $guidance';
    } else {
      return 'Please take immediate action. $guidance';
    }
  }

  /// Risk explanation replies
  String _getRiskExplanationReply(String tier, String primaryRisk, String guidance, String locale) {
    if (locale == 'hi') {
      if (tier == 'AMBER') {
        return '$tier स्तर है क्योंकि $primaryRisk के संकेत हैं। $guidance';
      } else if (tier == 'RED') {
        return '$tier स्तर गंभीर है। $primaryRisk की वजह से। $guidance';
      } else {
        return 'आपकी सेहत स्थिर है। $guidance';
      }
    }

    if (tier == 'AMBER') {
      return '$tier tier due to $primaryRisk indicators. $guidance';
    } else if (tier == 'RED') {
      return '$tier tier requires attention due to $primaryRisk. $guidance';
    } else {
      return 'Your health is stable. $guidance';
    }
  }

  /// Hydration reminder replies
  String _getHydrationReply(String tier, String locale) {
    if (locale == 'hi') {
      if (tier == 'AMBER' || tier == 'RED') {
        return 'पानी पीना विशेष रूप से महत्वपूर्ण है। थोड़ा पानी पिएं।';
      }
      return 'अच्छा, पानी पी लें। हाइड्रेटेड रहें।';
    }

    if (tier == 'AMBER' || tier == 'RED') {
      return 'Staying hydrated is especially important right now. Please drink some water.';
    }
    return 'Good idea! Stay hydrated and drink some water.';
  }

  /// SOS replies
  String _getSosReply(String locale) {
    if (locale == 'hi') {
      return 'आपातकालीन स्थिति सक्रिय करने के लिए तैयार है। कृपया पुष्टि करें।';
    }
    return 'Emergency SOS ready to activate. Please confirm on screen.';
  }

  /// Cancel SOS replies
  String _getCancelSosReply(String locale) {
    if (locale == 'hi') {
      return 'एसओएस रद्द कर दिया गया है।';
    }
    return 'SOS cancelled. I\'m here if you need anything else.';
  }

  /// Community replies
  String _getCommunityReply(String locale) {
    if (locale == 'hi') {
      return 'कम्युनिटी स्क्रीन खोल रहा हूँ।';
    }
    return 'Opening community screen for you.';
  }

  /// Devices replies
  String _getDevicesReply(String locale) {
    if (locale == 'hi') {
      return 'डिवाइस स्क्रीन खोल रहा हूँ।';
    }
    return 'Opening devices screen for you.';
  }

  /// Unknown intent replies
  String _getUnknownReply(String locale) {
    if (locale == 'hi') {
      return 'मुझे समझ नहीं आया। क्या आप अपनी सेहत जांचना चाहते हैं?';
    }
    return 'I didn\'t quite catch that. Would you like me to check your health status?';
  }

  /// Get appropriate mood for intent and risk summary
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

  /// Check if real LLM backend is available
  bool get isRealLlmAvailable => _useRealLlm;

  /// Get the name of the LLM backend being used
  String get backendName => _llmBackend?.backendName ?? 'Template Engine';
}

/// Mock LLM backend for testing
class MockLlmBackend implements LlmBackend {
  final String _name;
  final bool _isAvailable;
  final String Function(String)? _responseGenerator;

  MockLlmBackend({
    String name = 'Mock LLM',
    bool isAvailable = true,
    String Function(String)? responseGenerator,
  })  : _name = name,
        _isAvailable = isAvailable,
        _responseGenerator = responseGenerator;

  @override
  Future<String> generateResponse(String prompt) async {
    if (_responseGenerator != null) {
      return _responseGenerator!(prompt);
    }
    return 'Mock response for: $prompt';
  }

  @override
  bool get isAvailable => _isAvailable;

  @override
  String get backendName => _name;
}

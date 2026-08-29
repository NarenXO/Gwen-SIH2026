import 'dart:async';
import 'voice_models.dart';
import 'voice_intent_parser.dart';
import 'offline_qwen_service.dart';
import 'online_grok_service.dart';
import 'voice_guardrails.dart';
import '../../backend/risk_engine/risk_models.dart';

/// Speech-to-Text service abstraction
abstract class SttService {
  /// Start listening and return transcript when complete
  Future<String> listen();
  
  /// Stop listening immediately
  Future<void> stop();
  
  /// Check if microphone permission is granted
  Future<bool> hasPermission();
  
  /// Request microphone permission
  Future<bool> requestPermission();
  
  /// Check if currently listening
  bool get isListening;
}

/// Text-to-Speech service abstraction
abstract class TtsService {
  /// Speak the given text
  Future<void> speak(String text);
  
  /// Stop current speech
  Future<void> stop();
  
  /// Check if currently speaking
  bool get isSpeaking;
  
  /// Set language/locale
  Future<void> setLanguage(String locale);
}

/// Main voice assistant orchestrator service
class VoiceAssistantService {
  final VoiceIntentParser _intentParser;
  final OfflineQwenService _offlineService;
  final OnlineGrokService _onlineService;
  final SttService _sttService;
  final TtsService _ttsService;
  
  // State
  VoicePhase _currentPhase = VoicePhase.idle;
  VoiceMode _currentMode = VoiceMode.qwenOffline;
  RiskAssessmentOutput? _currentRiskAssessment;
  String _currentLocale = 'en';
  bool _isOnlineEnabled = false;
  
  // Streams
  final _phaseController = StreamController<VoicePhase>.broadcast();
  final _responseController = StreamController<VoiceResponse>.broadcast();
  
  // Callbacks
  VoidCallback? _onSosRequested;
  VoidCallback? _onCancelSos;
  VoidCallback? _onOpenCommunity;
  VoidCallback? _onOpenDevices;
  Function(String)? _onMoodChanged;

  VoiceAssistantService({
    VoiceIntentParser? intentParser,
    OfflineQwenService? offlineService,
    OnlineGrokService? onlineService,
    required SttService sttService,
    required TtsService ttsService,
  })  : _intentParser = intentParser ?? VoiceIntentParser(),
        _offlineService = offlineService ?? OfflineQwenService(),
        _onlineService = onlineService ?? OnlineGrokService(
          fallbackService: offlineService ?? OfflineQwenService(),
        ),
        _sttService = sttService,
        _ttsService = ttsService;

  /// Stream of voice phase changes
  Stream<VoicePhase> get phaseStream => _phaseController.stream;

  /// Stream of voice responses
  Stream<VoiceResponse> get responseStream => _responseController.stream;

  /// Current voice phase
  VoicePhase get currentPhase => _currentPhase;

  /// Current voice mode
  VoiceMode get currentMode => _currentMode;

  /// Set current risk assessment for context
  void setRiskAssessment(RiskAssessmentOutput assessment) {
    _currentRiskAssessment = assessment;
  }

  /// Set current locale
  void setLocale(String locale) {
    _currentLocale = locale;
    _ttsService.setLanguage(locale);
  }

  /// Enable/disable online mode (Groq)
  void setOnlineMode(bool enabled) {
    _isOnlineEnabled = enabled;
    _currentMode = enabled ? VoiceMode.grokOnline : VoiceMode.qwenOffline;
  }

  /// Set SOS callback
  void setOnSosRequested(VoidCallback callback) {
    _onSosRequested = callback;
  }

  /// Set cancel SOS callback
  void setOnCancelSos(VoidCallback callback) {
    _onCancelSos = callback;
  }

  /// Set open community callback
  void setOnOpenCommunity(VoidCallback callback) {
    _onOpenCommunity = callback;
  }

  /// Set open devices callback
  void setOnOpenDevices(VoidCallback callback) {
    _onOpenDevices = callback;
  }

  /// Set mood changed callback
  void setOnMoodChanged(Function(String) callback) {
    _onMoodChanged = callback;
  }

  /// Start listening for voice input
  Future<void> startListening() async {
    if (_currentPhase == VoicePhase.listening) {
      return; // Already listening
    }

    // Check permission
    final hasPermission = await _sttService.hasPermission();
    if (!hasPermission) {
      final granted = await _sttService.requestPermission();
      if (!granted) {
        _setPhase(VoicePhase.error);
        return;
      }
    }

    try {
      _setPhase(VoicePhase.listening);
      final transcript = await _sttService.listen();
      await _processTranscript(transcript);
    } catch (e) {
      _setPhase(VoicePhase.error);
      rethrow;
    }
  }

  /// Stop listening immediately
  Future<void> stopListening() async {
    if (_currentPhase == VoicePhase.listening) {
      await _sttService.stop();
      _setPhase(VoicePhase.idle);
    }
  }

  /// Process text input directly (without microphone)
  Future<VoiceResponse> ask(String text) async {
    return await _processTranscript(text);
  }

  /// Process transcript and generate response
  Future<VoiceResponse> _processTranscript(String transcript) async {
    if (transcript.trim().isEmpty) {
      _setPhase(VoicePhase.idle);
      return VoiceResponse(
        replyText: 'I didn\'t hear anything.',
        intent: VoiceIntent.unknown,
        gwenMood: 'curious',
        modeUsed: _currentMode,
        isOffline: _currentMode == VoiceMode.qwenOffline,
      );
    }

    try {
      // Parse intent
      _setPhase(VoicePhase.thinking);
      final intent = _intentParser.parseIntent(transcript, locale: _currentLocale);

      // Handle action intents immediately
      if (_handleActionIntent(intent)) {
        _setPhase(VoicePhase.idle);
        return VoiceResponse(
          replyText: _getActionResponse(intent),
          intent: intent,
          gwenMood: _getMoodForIntent(intent),
          modeUsed: _currentMode,
          isOffline: _currentMode == VoiceMode.qwenOffline,
        );
      }

      // Build risk summary
      final riskSummary = _buildRiskSummary();
      final request = VoiceRequest(
        transcript: transcript,
        timestamp: DateTime.now(),
        locale: _currentLocale,
      );

      // Generate response
      VoiceResponse response;
      if (_isOnlineEnabled) {
        response = await _onlineService.generateResponse(
          request: request,
          riskSummary: riskSummary,
          intent: intent,
        );
      } else {
        response = await _offlineService.generateResponse(
          request: request,
          riskSummary: riskSummary,
          intent: intent,
        );
      }

      // Update mood based on response
      _updateMood(response.gwenMood);

      // Speak response
      _setPhase(VoicePhase.speaking);
      await _ttsService.speak(response.replyText);

      _setPhase(VoicePhase.idle);
      _responseController.add(response);

      return response;
    } catch (e) {
      _setPhase(VoicePhase.error);
      rethrow;
    }
  }

  /// Handle action intents that don't require voice response
  bool _handleActionIntent(VoiceIntent intent) {
    switch (intent) {
      case VoiceIntent.startSos:
        _onSosRequested?.call();
        return true;
      case VoiceIntent.cancelSos:
        _onCancelSos?.call();
        return true;
      case VoiceIntent.openCommunity:
        _onOpenCommunity?.call();
        return true;
      case VoiceIntent.openDevices:
        _onOpenDevices?.call();
        return true;
      default:
        return false;
    }
  }

  /// Get response text for action intents
  String _getActionResponse(VoiceIntent intent) {
    switch (intent) {
      case VoiceIntent.startSos:
        return _currentLocale == 'hi' 
            ? 'आपातकालीन सक्रिय कर रहा हूँ।' 
            : 'Activating emergency mode.';
      case VoiceIntent.cancelSos:
        return _currentLocale == 'hi' 
            ? 'आपातकालीन रद्द कर दिया।' 
            : 'Emergency cancelled.';
      case VoiceIntent.openCommunity:
        return _currentLocale == 'hi' 
            ? 'कम्युनिटी खोल रहा हूँ।' 
            : 'Opening community.';
      case VoiceIntent.openDevices:
        return _currentLocale == 'hi' 
            ? 'डिवाइस खोल रहा हूँ।' 
            : 'Opening devices.';
      default:
        return '';
    }
  }

  /// Build risk summary from current assessment
  RiskSummaryForLlm _buildRiskSummary() {
    if (_currentRiskAssessment == null) {
      // Default safe summary if no assessment available
      return RiskSummaryForLlm(
        tier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        guidanceText: 'No current risk data available.',
        baselineStatus: BaselineStatus.learning,
        mood: 'calm',
      );
    }
    return RiskSummaryForLlm.fromRiskAssessment(_currentRiskAssessment!);
  }

  /// Update mood through callback
  void _updateMood(String mood) {
    _onMoodChanged?.call(mood);
  }

  /// Get mood for intent
  String _getMoodForIntent(VoiceIntent intent) {
    switch (intent) {
      case VoiceIntent.startSos:
        return 'alert';
      case VoiceIntent.cancelSos:
        return 'calm';
      case VoiceIntent.openCommunity:
        return 'happy';
      case VoiceIntent.openDevices:
        return 'focused';
      default:
        return 'curious';
    }
  }

  /// Set current phase and notify listeners
  void _setPhase(VoicePhase phase) {
    _currentPhase = phase;
    _phaseController.add(phase);
  }

  /// Dispose resources
  void dispose() {
    _phaseController.close();
    _responseController.close();
  }
}

/// Mock STT service for testing
class MockSttService implements SttService {
  final String Function()? _transcriptProvider;
  final bool Function()? _permissionProvider;
  bool _isListening = false;
  bool _hasPermission = true;

  MockSttService({
    String Function()? transcriptProvider,
    bool Function()? permissionProvider,
  })  : _transcriptProvider = transcriptProvider,
        _permissionProvider = permissionProvider;

  @override
  Future<String> listen() async {
    _isListening = true;
    // Simulate listening delay
    await Future.delayed(const Duration(milliseconds: 500));
    _isListening = false;
    return _transcriptProvider?.call() ?? 'Mock transcript';
  }

  @override
  Future<void> stop() async {
    _isListening = false;
  }

  @override
  Future<bool> hasPermission() async {
    return _permissionProvider?.call() ?? _hasPermission;
  }

  @override
  Future<bool> requestPermission() async {
    _hasPermission = true;
    return true;
  }

  @override
  bool get isListening => _isListening;

  /// Set permission state for testing
  void setPermissionState(bool granted) {
    _hasPermission = granted;
  }
}

/// Mock TTS service for testing
class MockTtsService implements TtsService {
  final List<String> spokenTexts = [];
  bool _isSpeaking = false;
  String _currentLocale = 'en';

  @override
  Future<void> speak(String text) async {
    _isSpeaking = true;
    spokenTexts.add(text);
    // Simulate speaking delay
    await Future.delayed(const Duration(milliseconds: 300));
    _isSpeaking = false;
  }

  @override
  Future<void> stop() async {
    _isSpeaking = false;
  }

  @override
  bool get isSpeaking => _isSpeaking;

  @override
  Future<void> setLanguage(String locale) async {
    _currentLocale = locale;
  }

  /// Get current locale for testing
  String get currentLocale => _currentLocale;

  /// Clear spoken texts for testing
  void clear() {
    spokenTexts.clear();
  }
}

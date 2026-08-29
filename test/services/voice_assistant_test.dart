import 'package:test/test.dart';
import 'package:gwen/services/voice/voice_models.dart';
import 'package:gwen/services/voice/voice_intent_parser.dart';
import 'package:gwen/services/voice/offline_qwen_service.dart';
import 'package:gwen/services/voice/online_grok_service.dart';
import 'package:gwen/services/voice/voice_guardrails.dart';
import 'package:gwen/services/voice/voice_assistant_service.dart';
import 'package:gwen/backend/risk_engine/risk_models.dart';

void main() {
  group('VoiceIntentParser Tests', () {
    final parser = VoiceIntentParser();

    test('Parse English checkStatus intent', () {
      final phrases = [
        'how am I',
        'what\'s my status',
        'current status',
        'my health',
        'how\'s my health',
        'check status',
        'health check',
        'am I ok',
        'am I okay',
        'tell me my status',
      ];

      for (final phrase in phrases) {
        final intent = parser.parseIntent(phrase, locale: 'en');
        expect(intent, VoiceIntent.checkStatus, reason: 'Failed for: $phrase');
      }
    });

    test('Parse English explainRisk intent', () {
      final phrases = [
        'why amber',
        'why red',
        'why green',
        'explain the risk',
        'what\'s the risk',
        'risk level',
        'why warning',
        'explain warning',
        'what does this mean',
        'tell me about the risk',
        'risk explanation',
      ];

      for (final phrase in phrases) {
        final intent = parser.parseIntent(phrase, locale: 'en');
        expect(intent, VoiceIntent.explainRisk, reason: 'Failed for: $phrase');
      }
    });

    test('Parse English hydrateReminder intent', () {
      final phrases = [
        'I need water',
        'need water',
        'hydrate',
        'drink water',
        'remind me to drink',
        'water reminder',
        'thirsty',
        'drink something',
        'hydration',
      ];

      for (final phrase in phrases) {
        final intent = parser.parseIntent(phrase, locale: 'en');
        expect(intent, VoiceIntent.hydrateReminder, reason: 'Failed for: $phrase');
      }
    });

    test('Parse English startSos intent', () {
      final phrases = [
        'sos',
        'help',
        'emergency',
        'panic',
        'danger',
        'save me',
        'call for help',
        'i need help',
        'urgent',
      ];

      for (final phrase in phrases) {
        final intent = parser.parseIntent(phrase, locale: 'en');
        expect(intent, VoiceIntent.startSos, reason: 'Failed for: $phrase');
      }
    });

    test('Parse Hindi checkStatus intent', () {
      final phrases = [
        'मेरी सेहत कैसी है',
        'मैं कैसा हूँ',
        'स्थिति क्या है',
        'हेल्थ चेक',
        'मेरा स्वास्थ्य',
      ];

      for (final phrase in phrases) {
        final intent = parser.parseIntent(phrase, locale: 'hi');
        expect(intent, VoiceIntent.checkStatus, reason: 'Failed for: $phrase');
      }
    });

    test('Parse Hindi hydrateReminder intent', () {
      final phrases = [
        'पानी पिलाओ',
        'पानी चाहिए',
        'प्यास लगी है',
        'जल याद दिलाओ',
        'हाइड्रेट',
      ];

      for (final phrase in phrases) {
        final intent = parser.parseIntent(phrase, locale: 'hi');
        expect(intent, VoiceIntent.hydrateReminder, reason: 'Failed for: $phrase');
      }
    });

    test('Parse Hindi startSos intent', () {
      final phrases = [
        'मदद चाहिए',
        'बचाओ',
        'आपातकालीन',
        'खतरा',
        'एसओएस',
        'हेल्प',
      ];

      for (final phrase in phrases) {
        final intent = parser.parseIntent(phrase, locale: 'hi');
        expect(intent, VoiceIntent.startSos, reason: 'Failed for: $phrase');
      }
    });

    test('Unknown intent returns unknown', () {
      final intent = parser.parseIntent('random text that means nothing', locale: 'en');
      expect(intent, VoiceIntent.unknown);
    });

    test('Get intent confidence scores', () {
      final confidences = parser.getAllIntentConfidences('how am I doing', locale: 'en');
      expect(confidences[VoiceIntent.checkStatus]! > 0, true);
      expect(confidences[VoiceIntent.startSos]!, 0.0);
    });

    test('Detect emergency keywords', () {
      expect(parser.isEmergencyKeyword('help me', locale: 'en'), true);
      expect(parser.isEmergencyKeyword('sos emergency', locale: 'en'), true);
      expect(parser.isEmergencyKeyword('how am I', locale: 'en'), false);
    });

    test('Detect cancellation keywords', () {
      expect(parser.isCancellationKeyword('cancel sos', locale: 'en'), true);
      expect(parser.isCancellationKeyword('never mind', locale: 'en'), true);
      expect(parser.isCancellationKeyword('help me', locale: 'en'), false);
    });

    test('Locale support check', () {
      expect(VoiceIntentParser.isLocaleSupported('en'), true);
      expect(VoiceIntentParser.isLocaleSupported('hi'), true);
      expect(VoiceIntentParser.isLocaleSupported('fr'), false);
    });
  });

  group('OfflineQwenService Tests', () {
    test('Generate offline response for GREEN tier', () async {
      final service = OfflineQwenService();
      final request = VoiceRequest(
        transcript: 'how am I',
        timestamp: DateTime.now(),
        locale: 'en',
      );
      final riskSummary = RiskSummaryForLlm(
        tier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        guidanceText: 'Vitals are stable.',
        baselineStatus: BaselineStatus.personalized,
        mood: 'calm',
      );

      final response = await service.generateResponse(
        request: request,
        riskSummary: riskSummary,
        intent: VoiceIntent.checkStatus,
      );

      expect(response.modeUsed, VoiceMode.qwenOffline);
      expect(response.isOffline, true);
      expect(response.intent, VoiceIntent.checkStatus);
      expect(response.replyText, contains('stable'));
    });

    test('Generate offline response for AMBER tier', () async {
      final service = OfflineQwenService();
      final request = VoiceRequest(
        transcript: 'why amber',
        timestamp: DateTime.now(),
        locale: 'en',
      );
      final riskSummary = RiskSummaryForLlm(
        tier: RiskTier.amber,
        primaryRisk: PrimaryRisk.heatStress,
        guidanceText: 'Stay hydrated and cool.',
        baselineStatus: BaselineStatus.personalized,
        mood: 'worried',
      );

      final response = await service.generateResponse(
        request: request,
        riskSummary: riskSummary,
        intent: VoiceIntent.explainRisk,
      );

      expect(response.modeUsed, VoiceMode.qwenOffline);
      expect(response.isOffline, true);
      expect(response.replyText, contains('AMBER'));
    });

    test('Generate offline response for RED tier', () async {
      final service = OfflineQwenService();
      final request = VoiceRequest(
        transcript: 'help me',
        timestamp: DateTime.now(),
        locale: 'en',
      );
      final riskSummary = RiskSummaryForLlm(
        tier: RiskTier.red,
        primaryRisk: PrimaryRisk.respiratory,
        guidanceText: 'Seek fresh air immediately.',
        baselineStatus: BaselineStatus.personalized,
        mood: 'emergency',
      );

      final response = await service.generateResponse(
        request: request,
        riskSummary: riskSummary,
        intent: VoiceIntent.startSos,
      );

      expect(response.modeUsed, VoiceMode.qwenOffline);
      expect(response.isOffline, true);
      expect(response.gwenMood, 'alert');
    });

    test('Generate Hindi response', () async {
      final service = OfflineQwenService();
      final request = VoiceRequest(
        transcript: 'पानी चाहिए',
        timestamp: DateTime.now(),
        locale: 'hi',
      );
      final riskSummary = RiskSummaryForLlm(
        tier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        guidanceText: 'Stay hydrated.',
        baselineStatus: BaselineStatus.personalized,
        mood: 'calm',
      );

      final response = await service.generateResponse(
        request: request,
        riskSummary: riskSummary,
        intent: VoiceIntent.hydrateReminder,
      );

      expect(response.replyText, contains('पानी') || contains('प्यास'));
    });

    test('Use real LLM backend when available', () async {
      final mockBackend = MockLlmBackend(
        name: 'Test LLM',
        isAvailable: true,
        responseGenerator: (prompt) => 'Real LLM response',
      );
      final service = OfflineQwenService(llmBackend: mockBackend);
      final request = VoiceRequest(
        transcript: 'how am I',
        timestamp: DateTime.now(),
        locale: 'en',
      );
      final riskSummary = RiskSummaryForLlm(
        tier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        guidanceText: 'Stable.',
        baselineStatus: BaselineStatus.personalized,
        mood: 'calm',
      );

      final response = await service.generateResponse(
        request: request,
        riskSummary: riskSummary,
        intent: VoiceIntent.checkStatus,
      );

      expect(response.replyText, 'Real LLM response');
      expect(service.isRealLlmAvailable, true);
    });

    test('Fallback to template when LLM backend fails', () async {
      final mockBackend = MockLlmBackend(
        name: 'Failing LLM',
        isAvailable: true,
        responseGenerator: (prompt) => throw Exception('LLM failed'),
      );
      final service = OfflineQwenService(llmBackend: mockBackend);
      final request = VoiceRequest(
        transcript: 'how am I',
        timestamp: DateTime.now(),
        locale: 'en',
      );
      final riskSummary = RiskSummaryForLlm(
        tier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        guidanceText: 'Stable.',
        baselineStatus: BaselineStatus.personalized,
        mood: 'calm',
      );

      final response = await service.generateResponse(
        request: request,
        riskSummary: riskSummary,
        intent: VoiceIntent.checkStatus,
      );

      expect(response.replyText, isNot('Real LLM response'));
      expect(response.modeUsed, VoiceMode.qwenOffline);
    });
  });

  group('OnlineGrokService Tests', () {
    test('Grok disabled uses offline fallback', () async {
      final offlineService = OfflineQwenService();
      final grokService = OnlineGrokService(
        apiKey: null,
        isEnabled: false,
        fallbackService: offlineService,
      );
      final request = VoiceRequest(
        transcript: 'how am I',
        timestamp: DateTime.now(),
        locale: 'en',
      );
      final riskSummary = RiskSummaryForLlm(
        tier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        guidanceText: 'Stable.',
        baselineStatus: BaselineStatus.personalized,
        mood: 'calm',
      );

      final response = await grokService.generateResponse(
        request: request,
        riskSummary: riskSummary,
        intent: VoiceIntent.checkStatus,
      );

      expect(response.modeUsed, VoiceMode.qwenOffline);
      expect(response.isOffline, true);
    });

    test('Grok timeout falls back to offline', () async {
      final offlineService = OfflineQwenService();
      final grokService = TestOnlineGrokService(
        shouldTimeout: true,
        fallbackService: offlineService,
      );
      final request = VoiceRequest(
        transcript: 'how am I',
        timestamp: DateTime.now(),
        locale: 'en',
      );
      final riskSummary = RiskSummaryForLlm(
        tier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        guidanceText: 'Stable.',
        baselineStatus: BaselineStatus.personalized,
        mood: 'calm',
      );

      final response = await grokService.generateResponse(
        request: request,
        riskSummary: riskSummary,
        intent: VoiceIntent.checkStatus,
      );

      expect(response.modeUsed, VoiceMode.qwenOffline);
      expect(response.isOffline, true);
    });

    test('Grok failure falls back to offline', () async {
      final offlineService = OfflineQwenService();
      final grokService = TestOnlineGrokService(
        shouldFail: true,
        fallbackService: offlineService,
      );
      final request = VoiceRequest(
        transcript: 'how am I',
        timestamp: DateTime.now(),
        locale: 'en',
      );
      final riskSummary = RiskSummaryForLlm(
        tier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        guidanceText: 'Stable.',
        baselineStatus: BaselineStatus.personalized,
        mood: 'calm',
      );

      final response = await grokService.generateResponse(
        request: request,
        riskSummary: riskSummary,
        intent: VoiceIntent.checkStatus,
      );

      expect(response.modeUsed, VoiceMode.qwenOffline);
      expect(response.isOffline, true);
    });

    test('Grok success returns online response', () async {
      final offlineService = OfflineQwenService();
      final grokService = TestOnlineGrokService(
        mockResponse: 'Grok response here',
        fallbackService: offlineService,
      );
      final request = VoiceRequest(
        transcript: 'how am I',
        timestamp: DateTime.now(),
        locale: 'en',
      );
      final riskSummary = RiskSummaryForLlm(
        tier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        guidanceText: 'Stable.',
        baselineStatus: BaselineStatus.personalized,
        mood: 'calm',
      );

      final response = await grokService.generateResponse(
        request: request,
        riskSummary: riskSummary,
        intent: VoiceIntent.checkStatus,
      );

      expect(response.modeUsed, VoiceMode.grokOnline);
      expect(response.isOffline, false);
      expect(response.replyText, 'Grok response here');
    });
  });

  group('VoiceGuardrails Tests', () {
    test('Detect raw vitals in payload', () {
      final payload = {
        'transcript': 'how am I',
        'heartRate': 80,
        'spo2': 98,
      };

      expect(
        () => VoiceGuardrails.assertNoRawVitals(payload),
        throwsA(isA<PrivacyViolationException>()),
      );
    });

    test('Detect GPS data in payload', () {
      final payload = {
        'transcript': 'help',
        'latitude': 37.7749,
        'longitude': -122.4194,
      };

      expect(
        () => VoiceGuardrails.assertNoRawVitals(payload),
        throwsA(isA<PrivacyViolationException>()),
      );
    });

    test('Allow safe payload', () {
      final payload = {
        'transcript': 'how am I',
        'tier': 'GREEN',
        'primary_risk': 'None',
        'guidance_text': 'Stable.',
      };

      expect(() => VoiceGuardrails.assertNoRawVitals(payload), returnsNormally);
    });

    test('Sanitize payload removes forbidden keys', () {
      final payload = {
        'transcript': 'how am I',
        'heartRate': 80,
        'tier': 'GREEN',
        'raw_data': 'should be removed',
      };

      final sanitized = VoiceGuardrails.sanitizePayload(payload);

      expect(sanitized.containsKey('heartRate'), false);
      expect(sanitized.containsKey('raw_data'), false);
      expect(sanitized.containsKey('transcript'), true);
      expect(sanitized.containsKey('tier'), true);
    });

    test('Detect diagnostic language', () {
      final diagnosticTexts = [
        'you have disease',
        'diagnosis shows',
        'you suffer from condition',
        'medical condition detected',
      ];

      for (final text in diagnosticTexts) {
        expect(VoiceGuardrails.containsDiagnosticLanguage(text), true);
      }
    });

    test('Filter diagnostic language', () {
      final text = 'You have a medical condition that needs attention.';
      final filtered = VoiceGuardrails.filterDiagnosticLanguage(text);

      expect(filtered, isNot(contains('you have')));
      expect(filtered, isNot(contains('medical condition')));
      expect(filtered, contains('your readings show'));
    });

    test('Validate safe response text', () {
      final safeText = 'Your readings show stable patterns. Stay hydrated.';
      expect(() => VoiceGuardrails.validateResponseText(safeText), returnsNormally);
    });

    test('Reject diagnostic response text', () {
      final diagnosticText = 'You have a disease that requires treatment.';
      expect(
        () => VoiceGuardrails.validateResponseText(diagnosticText),
        throwsA(isA<ResponseValidationException>()),
      );
    });

    test('RiskSummaryForLlm is safe for transmission', () {
      final summary = RiskSummaryForLlm(
        tier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        guidanceText: 'Stable.',
        baselineStatus: BaselineStatus.personalized,
        mood: 'calm',
      );

      expect(VoiceGuardrails.isRiskSummarySafe(summary), true);
    });
  });

  group('VoiceAssistantService Tests', () {
    test('Phase transitions: idle -> listening -> thinking -> speaking -> idle', () async {
      final mockStt = MockSttService(transcriptProvider: () => 'how am I');
      final mockTts = MockTtsService();
      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );

      final phases = <VoicePhase>[];
      service.phaseStream.listen(phases.add);

      expect(service.currentPhase, VoicePhase.idle);

      await service.startListening();
      expect(phases.contains(VoicePhase.listening), true);
      expect(phases.contains(VoicePhase.thinking), true);
      expect(phases.contains(VoicePhase.speaking), true);
      expect(phases.contains(VoicePhase.idle), true);
      expect(service.currentPhase, VoicePhase.idle);
    });

    test('Text input without microphone', () async {
      final mockStt = MockSttService();
      final mockTts = MockTtsService();
      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );

      final response = await service.ask('how am I');

      expect(response.intent, VoiceIntent.checkStatus);
      expect(mockTts.spokenTexts.length, 1);
      expect(mockTts.spokenTexts.first, response.replyText);
    });

    test('SOS intent fires callback without auto-sending', () async {
      final mockStt = MockSttService(transcriptProvider: () => 'help');
      final mockTts = MockTtsService();
      var sosFired = false;

      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );
      service.setOnSosRequested(() => sosFired = true);

      await service.startListening();

      expect(sosFired, true);
      expect(mockTts.spokenTexts.length, 0); // No TTS for SOS action
    });

    test('Cancel SOS intent fires callback', () async {
      final mockStt = MockSttService(transcriptProvider: () => 'cancel sos');
      final mockTts = MockTtsService();
      var cancelFired = false;

      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );
      service.setOnCancelSos(() => cancelFired = true);

      await service.startListening();

      expect(cancelFired, true);
    });

    test('Open community intent fires callback', () async {
      final mockStt = MockSttService(transcriptProvider: () => 'open community');
      final mockTts = MockTtsService();
      var communityFired = false;

      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );
      service.setOnOpenCommunity(() => communityFired = true);

      await service.startListening();

      expect(communityFired, true);
    });

    test('Open devices intent fires callback', () async {
      final mockStt = MockSttService(transcriptProvider: () => 'open devices');
      final mockTts = MockTtsService();
      var devicesFired = false;

      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );
      service.setOnOpenDevices(() => devicesFired = true);

      await service.startListening();

      expect(devicesFired, true);
    });

    test('Mood changed callback is invoked', () async {
      final mockStt = MockSttService(transcriptProvider: () => 'how am I');
      final mockTts = MockTtsService();
      String? newMood;

      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );
      service.setOnMoodChanged((mood) => newMood = mood);

      await service.startListening();

      expect(newMood, isNotNull);
      expect(newMood, isNotEmpty);
    });

    test('Risk assessment context is used', () async {
      final mockStt = MockSttService(transcriptProvider: () => 'how am I');
      final mockTts = MockTtsService();
      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );

      final assessment = RiskAssessmentOutput(
        tier: RiskTier.amber,
        primaryRisk: PrimaryRisk.heatStress,
        gwenMood: 'worried',
        guidanceText: 'Stay cool and hydrated.',
        anomalyScore: 0.6,
        baselineStatus: BaselineStatus.personalized,
      );
      service.setRiskAssessment(assessment);

      final response = await service.ask('how am I');

      expect(response.replyText, contains('AMBER') || contains('Stay alert'));
    });

    test('Locale change affects responses', () async {
      final mockStt = MockSttService(transcriptProvider: () => 'पानी चाहिए');
      final mockTts = MockTtsService();
      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );
      service.setLocale('hi');

      final response = await service.ask('पानी चाहिए');

      expect(response.replyText, contains('पानी') || contains('प्यास'));
      expect(mockTts.currentLocale, 'hi');
    });

    test('Online mode can be enabled', () {
      final mockStt = MockSttService();
      final mockTts = MockTtsService();
      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );

      expect(service.currentMode, VoiceMode.qwenOffline);

      service.setOnlineMode(true);
      expect(service.currentMode, VoiceMode.grokOnline);

      service.setOnlineMode(false);
      expect(service.currentMode, VoiceMode.qwenOffline);
    });

    test('Microphone permission denied sets error phase', () async {
      final mockStt = MockSttService(
        permissionProvider: () => false,
      );
      final mockTts = MockTtsService();
      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );

      await service.startListening();

      expect(service.currentPhase, VoicePhase.error);
    });

    test('Empty transcript returns unknown response', () async {
      final mockStt = MockSttService(transcriptProvider: () => '');
      final mockTts = MockTtsService();
      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );

      final response = await service.startListening();

      expect(response.intent, VoiceIntent.unknown);
      expect(response.replyText, contains('didn\'t hear'));
    });

    test('Stop listening cancels active listening', () async {
      final mockStt = MockSttService(transcriptProvider: () => 'delayed response');
      final mockTts = MockTtsService();
      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );

      // Start listening in background
      final listeningFuture = service.startListening();
      
      // Immediately stop
      await service.stopListening();

      expect(service.currentPhase, VoicePhase.idle);
      expect(mockStt.isListening, false);
    });
  });

  group('Integration Tests', () {
    test('Complete flow: English status check with GREEN tier', () async {
      final mockStt = MockSttService(transcriptProvider: () => 'how am I');
      final mockTts = MockTtsService();
      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );

      final assessment = RiskAssessmentOutput(
        tier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        gwenMood: 'calm',
        guidanceText: 'All vitals stable.',
        anomalyScore: 0.1,
        baselineStatus: BaselineStatus.personalized,
      );
      service.setRiskAssessment(assessment);

      final response = await service.ask('how am I');

      expect(response.intent, VoiceIntent.checkStatus);
      expect(response.modeUsed, VoiceMode.qwenOffline);
      expect(response.isOffline, true);
      expect(response.gwenMood, 'calm');
      expect(mockTts.spokenTexts.length, 1);
    });

    test('Complete flow: Hindi hydration reminder with AMBER tier', () async {
      final mockStt = MockSttService(transcriptProvider: () => 'पानी चाहिए');
      final mockTts = MockTtsService();
      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );
      service.setLocale('hi');

      final assessment = RiskAssessmentOutput(
        tier: RiskTier.amber,
        primaryRisk: PrimaryRisk.heatStress,
        gwenMood: 'worried',
        guidanceText: 'Stay cool and drink water.',
        anomalyScore: 0.7,
        baselineStatus: BaselineStatus.personalized,
      );
      service.setRiskAssessment(assessment);

      final response = await service.ask('पानी चाहिए');

      expect(response.intent, VoiceIntent.hydrateReminder);
      expect(response.gwenMood, 'hydrating');
      expect(response.replyText, contains('पानी') || contains('प्यास'));
    });

    test('Complete flow: SOS with RED tier', () async {
      final mockStt = MockSttService(transcriptProvider: () => 'help emergency');
      final mockTts = MockTtsService();
      var sosFired = false;

      final service = VoiceAssistantService(
        sttService: mockStt,
        ttsService: mockTts,
      );
      service.setOnSosRequested(() => sosFired = true);

      final assessment = RiskAssessmentOutput(
        tier: RiskTier.red,
        primaryRisk: PrimaryRisk.respiratory,
        gwenMood: 'emergency',
        guidanceText: 'Seek immediate help.',
        anomalyScore: 0.9,
        baselineStatus: BaselineStatus.personalized,
      );
      service.setRiskAssessment(assessment);

      await service.ask('help emergency');

      expect(sosFired, true);
      expect(mockTts.spokenTexts.length, 0); // No TTS for SOS
    });
  });
}

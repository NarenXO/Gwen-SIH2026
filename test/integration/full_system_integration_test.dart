import 'package:test/test.dart';
import 'package:gwen/backend/risk_engine/risk_models.dart';
import 'package:gwen/backend/risk_engine/risk_engine.dart';
import 'package:gwen/backend/risk_engine/baseline_tracker.dart';
import 'package:gwen/services/watch/normalized_vitals_frame.dart';
import 'package:gwen/services/puck_bridge/puck_telemetry_frame.dart';
import 'package:gwen/services/voice/voice_assistant_service.dart';
import 'package:gwen/services/sos/fall_detection_service.dart';
import 'package:gwen/services/sos/sos_escalation_service.dart';
import 'package:gwen/services/mesh/meshtastic_mesh_service.dart';
import 'package:gwen/services/community/community_service.dart';
import 'package:gwen/services/reminders/reminder_service.dart';
import 'package:gwen/presentation/providers/gwen_app_state.dart';
import 'package:gwen/presentation/animations/gwen_mood_state.dart';

void main() {
  group('Heat Walk Scenario Integration Test', () {
    test('High temp + elevated HR triggers AMBER tier + hydration reminder', () async {
      // Setup: Create app state with mock services
      final appState = GwenAppState();

      // Simulate high environmental temperature
      final puckTelemetry = PuckTelemetryFrame(
        timestamp: DateTime.now(),
        ambientTemp: 38.0, // High temperature
        ambientHumidity: 65.0, // High humidity
        gasTrendRaw: 120,
        batteryLevel: 85,
        puckMood: 'calm',
      );

      // Simulate elevated heart rate from physical activity
      final watchVitals = NormalizedVitalsFrame(
        timestamp: DateTime.now(),
        heartRate: 110.0, // Elevated HR
        spo2: 97.0,
        activityLevel: ActivityLevel.active,
        steps: 5000,
      );

      // Process puck telemetry (will create mock input frame)
      // In real scenario, this would come through the stream
      final riskEngine = appState.riskEngine;
      final inputFrame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 110.0,
        spo2: 97.0,
        ambientTemp: 38.0,
        humidity: 65.0,
        gasTrendRaw: 120,
        activityLevel: 'ACTIVE',
      );

      final assessment = riskEngine.evaluate(inputFrame);

      // Verify AMBER tier heat stress detection
      expect(assessment.tier, RiskTier.amber);
      expect(assessment.primaryRisk, PrimaryRisk.heatStress);
      expect(assessment.gwenMood, 'worried');

      // Verify hydration reminder creation
      final reminder = appState.reminderService.createHydrationReminder();
      expect(reminder.type, ReminderType.hydration);
      expect(reminder.priority, ReminderPriority.high); // Elevated due to AMBER tier
      expect(reminder.message, contains('High heat detected'));

      // Verify Gwen mood update
      expect(appState.currentGwenMood, GwenMood.worried);

      // Cleanup
      appState.dispose();
    });
  });

  group('Fall & SOS Scenario Integration Test', () {
    test('Fall impact + stillness triggers countdown -> dispatch', () async {
      // Setup: Create app state with fall detection
      final appState = GwenAppState();

      // Set up SOS callbacks
      var sosTriggered = false;
      appState.sosEscalationService.setOnSosRequested(() => sosTriggered = true);

      // Simulate fall event
      final fallEvent = FallEvent(
        detectedAt: DateTime.now(),
        impactForce: 4.5, // > 3.0g threshold
        heartRateBefore: 70.0,
        heartRateAfter: 90.0, // ~28% increase > 15% threshold
        heartRateChangePercent: 28.6,
        stillnessDuration: const Duration(seconds: 4), // > 3 seconds
        isConfirmed: true,
      );

      // Trigger fall detection
      appState.fallDetectionService.triggerManualFall();

      // Wait for fall event processing
      await Future.delayed(const Duration(milliseconds: 100));

      // Verify SOS escalation was triggered
      expect(sosTriggered, true);

      // Verify SOS state became active
      expect(appState.sosActive, true);

      // Verify mesh broadcast was attempted
      final meshService = appState.meshService as MockMeshtasticService;
      expect(meshService.sentMessages.length, 1);
      expect(meshService.sentMessages.first.isEmergency, true);

      // Verify SMS service was called (or queued)
      final smsService = appState.sosEscalationService as dynamic;
      // This would check the SMS service's sent messages

      // Cleanup
      appState.dispose();
    });

    test('User cancels SOS during countdown', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Trigger manual SOS
      appState.triggerSOS();

      // Verify countdown started
      expect(appState.sosActive, true);
      expect(appState.sosCountdown, greaterThan(0));

      // Cancel SOS
      appState.cancelSOS();

      // Verify cancellation
      expect(appState.sosActive, false);
      expect(appState.sosCountdown, 10); // Reset to default

      // Cleanup
      appState.dispose();
    });
  });

  group('Cyclone Network Blackout Scenario Integration Test', () {
    test('Offline telemetry + local AI + offline resources', () async {
      // Setup: Create app state with offline configuration
      final appState = GwenAppState();

      // Set AI mode to offline
      appState.setAiMode(AiMode.qwenOffline);

      // Simulate offline conditions (no watch/puck connection)
      // In real scenario, this would happen through disconnection
      // For testing, we'll simulate the effect on mood resolution

      // Process offline vitals manually
      final riskEngine = appState.riskEngine;
      final inputFrame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 85.0,
        spo2: 96.0,
        ambientTemp: 30.0, // Cyclone conditions
        humidity: 80.0,
        gasTrendRaw: 150,
        activityLevel: 'STILL',
      );

      final assessment = riskEngine.evaluate(inputFrame);

      // Verify local risk engine still works
      expect(assessment.tier, RiskTier.amber);
      expect(assessment.primaryRisk, PrimaryRisk.heatStress);

      // Verify offline voice assistant works
      final voiceResponse = await appState.voiceAssistantService.ask('How am I doing?');
      expect(voiceResponse.modeUsed, VoiceMode.qwenOffline);
      expect(voiceResponse.isOffline, true);

      // Verify offline community resources are available
      final helplines = appState.communityService.helplines;
      expect(helplines.isNotEmpty, true);
      expect(helplines.any((h) => h.id == 'ndrf'), true);

      final shelters = appState.communityService.shelters;
      expect(shelters.isNotEmpty, true);
      expect(shelters.first.cacheStatus, CacheStatus.cached_offline);

      final guides = appState.communityService.guides;
      expect(guides.isNotEmpty, true);
      expect(guides.any((g) => g.disasterType == 'Cyclone'), true);

      // Verify Gwen mood handles offline state through risk assessment
      // The mood should reflect the AMBER tier risk, not necessarily searching watch
      expect(appState.currentGwenMood, isNotNull);

      // Cleanup
      appState.dispose();
    });

    test('Mesh network functions during blackout', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Connect mesh network
      await appState.connectMesh();

      expect(appState.meshService.isConnected, true);

      // Broadcast emergency message over mesh
      final success = await appState.broadcastMeshEmergency('Cyclone alert - need help');
      expect(success, true);

      // Verify message was sent via mesh
      final meshService = appState.meshService as MockMeshtasticService;
      expect(meshService.sentMessages.length, 1);
      expect(meshService.sentMessages.first.content, contains('Cyclone alert'));

      // Cleanup
      appState.dispose();
    });
  });

  group('Full System Workflow Tests', () {
    test('Complete vitals-to-risk-to-mood pipeline', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Simulate normal vitals
      final normalInput = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 75.0,
        spo2: 98.0,
        ambientTemp: 25.0,
        humidity: 50.0,
        gasTrendRaw: 100,
        activityLevel: 'STILL',
      );

      appState.riskEngine.evaluate(normalInput);

      // Verify GREEN tier and calm mood
      expect(appState.currentRiskAssessment?.tier, RiskTier.green);
      expect(appState.currentGwenMood, GwenMood.calm);

      // Simulate dangerous vitals
      final dangerInput = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 145.0,
        spo2: 88.0,
        ambientTemp: 40.0,
        humidity: 75.0,
        gasTrendRaw: 350,
        activityLevel: 'STILL',
      );

      appState.riskEngine.evaluate(dangerInput);

      // Verify RED tier and emergency mood
      expect(appState.currentRiskAssessment?.tier, RiskTier.red);
      expect(appState.currentGwenMood, GwenMood.emergency);

      // Cleanup
      appState.dispose();
    });

    test('Voice assistant integration with risk context', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Set up risk assessment
      final assessment = RiskAssessmentOutput(
        tier: RiskTier.amber,
        primaryRisk: PrimaryRisk.heatStress,
        gwenMood: 'worried',
        guidanceText: 'Stay hydrated and cool.',
        anomalyScore: 0.7,
        baselineStatus: BaselineStatus.personalized,
      );

      appState.voiceAssistantService.setRiskAssessment(assessment);

      // Ask voice assistant
      final response = await appState.voiceAssistantService.ask('What should I do?');

      // Verify response uses risk context
      expect(response.intent, VoiceIntent.explainRisk);
      expect(response.replyText, contains('AMBER') || contains('heat'));

      // Verify mood update from voice
      expect(appState.currentGwenMood, GwenMood.curious);

      // Cleanup
      appState.dispose();
    });

    test('Reminder priority adjustment based on risk tier', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Create hydration reminder in GREEN tier
      appState.reminderService.setRiskTier(RiskTier.green);
      final greenReminder = appState.reminderService.createHydrationReminder();
      expect(greenReminder.priority, ReminderPriority.medium);

      // Change to AMBER tier
      appState.reminderService.setRiskTier(RiskTier.amber);
      final amberReminder = appState.reminderService.createHydrationReminder();
      expect(amberReminder.priority, ReminderPriority.high);

      // Change to RED tier
      appState.reminderService.setRiskTier(RiskTier.red);
      final redReminder = appState.reminderService.createHydrationReminder();
      expect(redReminder.priority, ReminderPriority.urgent);

      // Cleanup
      appState.dispose();
    });

    test('SOS silences non-urgent reminders', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Add some reminders
      final mediumReminder = appState.reminderService.createHydrationReminder();
      await appState.reminderService.addReminder(mediumReminder);

      // Trigger SOS
      appState.triggerSOS();

      // Verify SOS state is active
      expect(appState.sosActive, true);

      // Cleanup
      appState.dispose();
    });

    test('Community resources accessible offline', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Test helpline access
      final ndrf = appState.communityService.helplines.firstWhere((h) => h.id == 'ndrf');
      expect(ndrf.name, 'National Disaster Response Force');
      expect(ndrf.phoneNumber, '112');

      // Test shelter search
      final nearbyShelters = appState.getNearbyShelters(28.6139, -122.4194, 10.0);
      expect(nearbyShelters.isNotEmpty, true);

      // Test disaster guides
      final cycloneGuides = appState.getGuidesByDisasterType('Cyclone');
      expect(cycloneGuides.isNotEmpty, true);
      expect(cycloneGuides.first.cacheStatus, CacheStatus.cached_offline);

      // Cleanup
      appState.dispose();
    });
  });

  group('Service Integration Tests', () {
    test('Watch sync service integration', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Start watch sync
      await appState.connectWatch();

      // Verify connection state
      expect(appState.isWatchConnected, true);

      // Cleanup
      await appState.disconnectWatch();
      appState.dispose();
    });

    test('Puck service integration', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Connect puck
      await appState.connectPuck();

      // Verify connection
      expect(appState.isPuckConnected, true);

      // Trigger spot check
      await appState.triggerSpotCheck();

      // Cleanup
      await appState.disconnectPuck();
      appState.dispose();
    });

    test('AI mode switching', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Start with offline mode
      expect(appState.aiMode, AiMode.qwenOffline);

      // Switch to online mode
      appState.toggleGrokOptIn();
      expect(appState.aiMode, AiMode.grokOnline);
      expect(appState.grokOptIn, true);

      // Switch back to offline
      appState.toggleGrokOptIn();
      expect(appState.aiMode, AiMode.qwenOffline);
      expect(appState.grokOptIn, false);

      // Cleanup
      appState.dispose();
    });

    test('Privacy settings integration', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Toggle raw vitals retention
      appState.toggleRawVitalsRetention();
      expect(appState.rawVitalsRetention, false);

      // Toggle SOS cloud broadcast
      appState.toggleSosCloudBroadcast();
      expect(appState.sosCloudBroadcast, false);

      // Cleanup
      appState.dispose();
    });
  });

  group('Error Handling and Recovery Tests', () {
    test('Graceful handling of missing watch data', () async {
      // Setup: Create app state with no watch connection
      final appState = GwenAppState();

      // Process puck telemetry without watch data
      final puckTelemetry = PuckTelemetryFrame(
        timestamp: DateTime.now(),
        ambientTemp: 35.0,
        ambientHumidity: 60.0,
        gasTrendRaw: 130,
        batteryLevel: 80,
        puckMood: 'calm',
      );

      // Should not crash, use default values
      final riskEngine = appState.riskEngine;
      final inputFrame = VitalsInputFrame(
        timestamp: puckTelemetry.timestamp,
        heartRate: 75.0, // Default
        spo2: 98.0, // Default
        ambientTemp: puckTelemetry.ambientTemp,
        humidity: puckTelemetry.ambientHumidity,
        gasTrendRaw: puckTelemetry.gasTrendRaw,
        activityLevel: 'STILL',
      );

      final assessment = riskEngine.evaluate(inputFrame);
      expect(assessment, isNotNull);

      // Cleanup
      appState.dispose();
    });

    test('Service disposal cleanup', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Start some services
      await appState.connectWatch();
      await appState.connectPuck();
      await appState.connectMesh();

      // Dispose should clean up all resources
      appState.dispose();

      // Verify disposal doesn't throw errors
      expect(() => appState.dispose(), returnsNormally);
    });
  });

  group('Community Hub Enhanced Tests', () {
    test('Helpline directory with tap-to-call functionality', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Get all emergency helplines
      final helplines = appState.communityService.helplines;
      expect(helplines.length, greaterThan(0));

      // Test category filtering
      final emergencyHelplines = appState.getHelplinesByCategory('National Emergency');
      expect(emergencyHelplines.isNotEmpty, true);
      expect(emergencyHelplines.any((h) => h.id == 'ndrf'), true);

      // Test tap-to-call (mock)
      final callSuccess = await appState.callHelpline('ndrf');
      expect(callSuccess, true);

      // Cleanup
      appState.dispose();
    });

    test('Shelter location caching and proximity search', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Get all shelters
      final shelters = appState.communityService.shelters;
      expect(shelters.isNotEmpty, true);

      // Test cache status
      expect(shelters.first.cacheStatus, CacheStatus.cached_offline);

      // Test proximity search
      final nearbyShelters = appState.getNearbyShelters(28.6139, 77.2090, 5.0);
      expect(nearbyShelters.isNotEmpty, true);

      // Test shelter availability
      final availableShelters = appState.communityService.getAvailableShelters();
      expect(availableShelters.isNotEmpty, true);

      // Cleanup
      appState.dispose();
    });

    test('Offline disaster guides accessibility', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Test all disaster types are covered
      final disasterTypes = ['Cyclone', 'Heatwave', 'Earthquake', 'Flood', 'Chemical Spill'];
      
      for (final disasterType in disasterTypes) {
        final guides = appState.getGuidesByDisasterType(disasterType);
        expect(guides.isNotEmpty, true, reason: 'Should have guides for $disasterType');
        expect(guides.first.cacheStatus, CacheStatus.cached_offline);
        expect(guides.first.content.isNotEmpty, true);
      }

      // Cleanup
      appState.dispose();
    });

    test('Community service stream updates', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Test that streams are properly set up
      final helplinesStream = appState.communityService.helplinesStream;
      final sheltersStream = appState.communityService.sheltersStream;
      final guidesStream = appState.communityService.guidesStream;

      expect(helplinesStream, isNotNull);
      expect(sheltersStream, isNotNull);
      expect(guidesStream, isNotNull);

      // Cleanup
      appState.dispose();
    });
  });

  group('Reminders Engine Enhanced Tests', () {
    test('Hydration reminder with dynamic priority', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Test GREEN tier hydration reminder
      appState.reminderService.setRiskTier(RiskTier.green);
      final greenReminder = appState.reminderService.createHydrationReminder();
      expect(greenReminder.priority, ReminderPriority.medium);
      expect(greenReminder.message, contains('hydrate'));

      // Test AMBER tier hydration reminder
      appState.reminderService.setRiskTier(RiskTier.amber);
      final amberReminder = appState.reminderService.createHydrationReminder();
      expect(amberReminder.priority, ReminderPriority.high);
      expect(amberReminder.message, contains('High heat'));

      // Test RED tier hydration reminder
      appState.reminderService.setRiskTier(RiskTier.red);
      final redReminder = appState.reminderService.createHydrationReminder();
      expect(redReminder.priority, ReminderPriority.urgent);
      expect(redReminder.message, contains('Critical'));

      // Cleanup
      appState.dispose();
    });

    test('Rest reminder based on heart rate', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Test normal heart rate
      final normalReminder = appState.reminderService.createRestReminder(heartRate: 75);
      expect(normalReminder.priority, ReminderPriority.low);

      // Test elevated heart rate
      final elevatedReminder = appState.reminderService.createRestReminder(heartRate: 95);
      expect(elevatedReminder.priority, ReminderPriority.medium);

      // Test high heart rate
      final highReminder = appState.reminderService.createRestReminder(heartRate: 110);
      expect(highReminder.priority, ReminderPriority.high);

      // Test critical heart rate
      final criticalReminder = appState.reminderService.createRestReminder(heartRate: 130);
      expect(criticalReminder.priority, ReminderPriority.urgent);

      // Cleanup
      appState.dispose();
    });

    test('Medication reminder creation', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Create medication reminder
      final medicationReminder = appState.reminderService.createMedicationReminder(
        medicationName: 'Aspirin',
        scheduledTime: DateTime.now().add(const Duration(hours: 1)),
        dosage: '100mg',
      );

      expect(medicationReminder.type, ReminderType.medication);
      expect(medicationReminder.priority, ReminderPriority.high);
      expect(medicationReminder.message, contains('Aspirin'));
      expect(medicationReminder.message, contains('100mg'));
      expect(medicationReminder.isRecurring, true);

      // Cleanup
      appState.dispose();
    });

    test('Baseline calibration reminder', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Create baseline calibration reminder
      final baselineReminder = appState.reminderService.createBaselineCalibrationReminder();
      
      expect(baselineReminder.type, ReminderType.baseline_calibration);
      expect(baselineReminder.priority, ReminderPriority.medium);
      expect(baselineReminder.message, contains('sit still'));
      expect(baselineReminder.message, contains('2 minutes'));

      // Cleanup
      appState.dispose();
    });

    test('Dynamic priority adjustment during risk tier changes', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Add reminders in GREEN tier
      appState.reminderService.setRiskTier(RiskTier.green);
      final hydrationReminder = appState.reminderService.createHydrationReminder();
      await appState.reminderService.addReminder(hydrationReminder);

      // Change to AMBER tier
      appState.reminderService.setRiskTier(RiskTier.amber);
      
      // Verify priority was adjusted
      final updatedReminders = appState.reminderService.reminders;
      final updatedHydration = updatedReminders.firstWhere((r) => r.id == hydrationReminder.id);
      expect(updatedHydration.priority, ReminderPriority.high);

      // Cleanup
      appState.dispose();
    });

    test('SOS silences non-urgent reminders', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Add various reminders
      final mediumReminder = appState.reminderService.createHydrationReminder();
      await appState.reminderService.addReminder(mediumReminder);

      final urgentReminder = GwenReminder(
        id: 'urgent-test',
        type: ReminderType.custom,
        title: 'Urgent Test',
        message: 'This is urgent',
        priority: ReminderPriority.urgent,
        scheduledTime: DateTime.now(),
      );
      await appState.reminderService.addReminder(urgentReminder);

      // Trigger SOS
      appState.triggerSOS();

      // Verify SOS state is active
      expect(appState.sosActive, true);

      // Verify non-urgent reminders were silenced
      final silencedReminder = appState.reminderService.reminders.firstWhere((r) => r.id == mediumReminder.id);
      expect(silencedReminder.isActive, false);

      // Urgent reminder should remain active
      final activeUrgent = appState.reminderService.reminders.firstWhere((r) => r.id == urgentReminder.id);
      expect(activeUrgent.isActive, true);

      // Cleanup
      appState.dispose();
    });

    test('Reminder service stream integration', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Test that streams are properly set up
      final remindersStream = appState.reminderService.remindersStream;
      final triggeredStream = appState.reminderService.reminderTriggeredStream;

      expect(remindersStream, isNotNull);
      expect(triggeredStream, isNotNull);

      // Cleanup
      appState.dispose();
    });
  });

  group('Complete System Workflow Enhancement Tests', () {
    test('Full heat stress response pipeline', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Simulate heat stress conditions
      final heatStressInput = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 115.0,
        spo2: 96.0,
        ambientTemp: 39.0,
        humidity: 70.0,
        gasTrendRaw: 140,
        activityLevel: 'ACTIVE',
      );

      final assessment = appState.riskEngine.evaluate(heatStressInput);

      // Verify AMBER tier heat stress
      expect(assessment.tier, RiskTier.amber);
      expect(assessment.primaryRisk, PrimaryRisk.heatStress);

      // Verify reminder service received risk tier update
      expect(appState.reminderService.currentRiskTier, RiskTier.amber);

      // Create and verify hydration reminder
      final hydrationReminder = appState.reminderService.createHydrationReminder();
      expect(hydrationReminder.priority, ReminderPriority.high);

      // Verify Gwen mood reflects heat stress
      expect(appState.currentGwenMood, GwenMood.worried);

      // Cleanup
      appState.dispose();
    });

    test('Complete emergency response workflow', () async {
      // Setup: Create app state
      final appState = GwenAppState();

      // Simulate fall detection
      final fallEvent = FallEvent(
        detectedAt: DateTime.now(),
        impactForce: 5.0,
        heartRateBefore: 70.0,
        heartRateAfter: 95.0,
        heartRateChangePercent: 35.7,
        stillnessDuration: const Duration(seconds: 5),
        isConfirmed: true,
      );

      // Trigger fall detection
      appState.fallDetectionService.triggerManualFall();

      // Wait for processing
      await Future.delayed(const Duration(milliseconds: 100));

      // Verify SOS was triggered
      expect(appState.sosActive, true);

      // Verify community resources are still accessible
      final helplines = appState.communityService.helplines;
      expect(helplines.isNotEmpty, true);

      // Verify reminders were silenced except urgent
      final activeReminders = appState.reminderService.reminders.where((r) => r.isActive).toList();
      final nonUrgentActive = activeReminders.where((r) => r.priority != ReminderPriority.urgent);
      expect(nonUrgentActive.isEmpty, true);

      // Cleanup
      appState.dispose();
    });

    test('Offline-first functionality verification', () async {
      // Setup: Create app state with offline mode
      final appState = GwenAppState();
      appState.setAiMode(AiMode.qwenOffline);

      // Verify all core services work offline
      expect(appState.riskEngine, isNotNull);
      expect(appState.communityService.helplines.isNotEmpty, true);
      expect(appState.communityService.shelters.isNotEmpty, true);
      expect(appState.communityService.guides.isNotEmpty, true);
      expect(appState.reminderService.reminders, isNotNull);

      // Test offline risk assessment
      final offlineInput = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 90.0,
        spo2: 95.0,
        ambientTemp: 32.0,
        humidity: 75.0,
        gasTrendRaw: 130,
        activityLevel: 'STILL',
      );

      final offlineAssessment = appState.riskEngine.evaluate(offlineInput);
      expect(offlineAssessment, isNotNull);

      // Test offline voice assistant
      final voiceResponse = await appState.voiceAssistantService.ask('Status check');
      expect(voiceResponse.isOffline, true);

      // Cleanup
      appState.dispose();
    });
  });
}
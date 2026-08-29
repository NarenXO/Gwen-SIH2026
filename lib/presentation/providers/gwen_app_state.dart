import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../backend/risk_engine/risk_models.dart';
import '../../backend/risk_engine/risk_engine.dart';
import '../../backend/risk_engine/baseline_tracker.dart';
import '../../services/watch/normalized_vitals_frame.dart';
import '../../services/watch/watch_sync_service.dart';
import '../../services/watch/mock_watch_service.dart';
import '../../services/puck_bridge/puck_telemetry_frame.dart';
import '../../services/puck_bridge/puck_bridge_interface.dart';
import '../../services/puck_bridge/mock_puck_service.dart';
import '../../services/puck_bridge/puck_ble_service.dart';
import '../../services/voice/voice_assistant_service.dart';
import '../../services/voice/voice_models.dart';
import '../../services/sos/fall_detection_service.dart';
import '../../services/sos/sos_escalation_service.dart';
import '../../services/sos/sos_outbox_queue.dart';
import '../../services/mesh/meshtastic_mesh_service.dart';
import '../../services/community/community_service.dart';
import '../../services/reminders/reminder_service.dart';
import '../../presentation/animations/gwen_mood_state.dart';

enum AiMode { qwenOffline, grokOnline }

class GwenAppState extends ChangeNotifier {
  // Core services
  final TwoStageRiskEngine _riskEngine;
  final BaselineTracker _baselineTracker;
  final WatchSyncService _watchSyncService;
  final MockWatchService _mockWatchService;
  IPuckBridgeService _puckService;
  
  // New services
  final VoiceAssistantService _voiceAssistantService;
  final FallDetectionService _fallDetectionService;
  final SosEscalationService _sosEscalationService;
  final SosOutboxQueue _sosOutboxQueue;
  final IMeshService _meshService;
  final CommunityService _communityService;
  final ReminderService _reminderService;
  
  // AI mode
  AiMode _aiMode = AiMode.qwenOffline;
  
  // Current risk assessment
  RiskAssessmentOutput? _currentRiskAssessment;
  
  // Latest vitals from watch
  NormalizedVitalsFrame? _latestWatchVitals;
  
  // Latest telemetry from puck
  PuckTelemetryFrame? _latestPuckTelemetry;
  
  // Connection states
  bool _isWatchConnected = false;
  bool _isPuckConnected = false;
  
  // Data sync status
  DateTime? _lastDataSync;
  String _syncStatus = 'Disconnected';
  
  // Privacy settings
  bool _grokOptIn = false;
  bool _rawVitalsRetention = true;
  bool _sosCloudBroadcast = true;
  
  // Onboarding state
  bool _hasCompletedOnboarding = false;
  int _onboardingStep = 0;
  
  // SOS state
  bool _sosActive = false;
  Timer? _sosCountdownTimer;
  int _sosCountdown = 10;
  
  // Voice assistant state
  VoicePhase _voicePhase = VoicePhase.idle;
  GwenMood _currentGwenMood = GwenMood.calm;
  
  // Stream subscriptions
  StreamSubscription? _watchVitalsSubscription;
  StreamSubscription? _puckTelemetrySubscription;
  StreamSubscription? _puckConnectionSubscription;
  StreamSubscription? _voicePhaseSubscription;
  StreamSubscription? _voiceResponseSubscription;
  StreamSubscription? _fallEventSubscription;
  StreamSubscription? _sosStateSubscription;
  StreamSubscription? _reminderTriggeredSubscription;

  GwenAppState({
    TwoStageRiskEngine? riskEngine,
    BaselineTracker? baselineTracker,
    WatchSyncService? watchSyncService,
    MockWatchService? mockWatchService,
    IPuckBridgeService? puckService,
    VoiceAssistantService? voiceAssistantService,
    FallDetectionService? fallDetectionService,
    SosEscalationService? sosEscalationService,
    SosOutboxQueue? sosOutboxQueue,
    IMeshService? meshService,
    CommunityService? communityService,
    ReminderService? reminderService,
  })  : _riskEngine = riskEngine ?? TwoStageRiskEngine(),
        _baselineTracker = baselineTracker ?? BaselineTracker(),
        _watchSyncService = watchSyncService,
        _mockWatchService = mockWatchService ?? MockWatchService(),
        _puckService = puckService ?? MockPuckService(),
        _voiceAssistantService = voiceAssistantService ?? _createDefaultVoiceService(),
        _fallDetectionService = fallDetectionService ?? FallDetectionService(),
        _sosEscalationService = sosEscalationService ?? _createDefaultSosService(),
        _sosOutboxQueue = sosOutboxQueue ?? _createDefaultOutboxQueue(),
        _meshService = meshService ?? MockMeshtasticService(),
        _communityService = communityService ?? _createDefaultCommunityService(),
        _reminderService = reminderService ?? _createDefaultReminderService() {
    // Initialize streams
    _initializeStreams();
  }

  // Helper methods to create default services
  VoiceAssistantService _createDefaultVoiceService() {
    return VoiceAssistantService(
      sttService: MockSttService(),
      ttsService: MockTtsService(),
    );
  }

  SosEscalationService _createDefaultSosService() {
    return SosEscalationService(
      smsService: MockSmsService(),
      outboxQueue: _createDefaultOutboxQueue(),
      meshService: MockMeshtasticService(),
    );
  }

  SosOutboxQueue _createDefaultOutboxQueue() {
    return SosOutboxQueue(
      connectivityMonitor: MockConnectivityMonitor(),
      smsService: MockSmsService(),
    );
  }

  CommunityService _createDefaultCommunityService() {
    return CommunityService(
      phoneCallService: MockPhoneCallService(),
    );
  }

  ReminderService _createDefaultReminderService() {
    return ReminderService(
      notificationService: MockNotificationService(),
      voiceService: MockVoiceService(),
    );
  }

  // Getters
  RiskAssessmentOutput? get currentRiskAssessment => _currentRiskAssessment;
  NormalizedVitalsFrame? get latestWatchVitals => _latestWatchVitals;
  PuckTelemetryFrame? get latestPuckTelemetry => _latestPuckTelemetry;
  bool get isWatchConnected => _isWatchConnected;
  bool get isPuckConnected => _isPuckConnected;
  AiMode get aiMode => _aiMode;
  String get aiModeString => _aiMode == AiMode.qwenOffline ? 'Qwen Offline' : 'Grok Online';
  DateTime? get lastDataSync => _lastDataSync;
  String get syncStatus => _syncStatus;
  bool get grokOptIn => _grokOptIn;
  bool get rawVitalsRetention => _rawVitalsRetention;
  bool get sosCloudBroadcast => _sosCloudBroadcast;
  bool get hasCompletedOnboarding => _hasCompletedOnboarding;
  int get onboardingStep => _onboardingStep;
  bool get sosActive => _sosActive;
  int get sosCountdown => _sosCountdown;
  VoicePhase get voicePhase => _voicePhase;
  GwenMood get currentGwenMood => _currentGwenMood;
  
  TwoStageRiskEngine get riskEngine => _riskEngine;
  BaselineTracker get baselineTracker => _baselineTracker;
  WatchSyncService get watchSyncService => _watchSyncService;
  MockWatchService get mockWatchService => _mockWatchService;
  IPuckBridgeService get puckService => _puckService;
  VoiceAssistantService get voiceAssistantService => _voiceAssistantService;
  FallDetectionService get fallDetectionService => _fallDetectionService;
  SosEscalationService get sosEscalationService => _sosEscalationService;
  SosOutboxQueue get sosOutboxQueue => _sosOutboxQueue;
  IMeshService get meshService => _meshService;
  CommunityService get communityService => _communityService;
  ReminderService get reminderService => _reminderService;

  // Initialize streams
  void _initializeStreams() {
    // Subscribe to watch vitals
    if (_watchSyncService != null) {
      _watchVitalsSubscription = _watchSyncService.vitalsStream.listen((vitals) {
        _latestWatchVitals = vitals;
        _lastDataSync = DateTime.now();
        _syncStatus = 'Live';
        _processVitalsForRisk(vitals);
        notifyListeners();
      });
    }

    // Subscribe to puck telemetry
    _puckTelemetrySubscription = _puckService.telemetryStream.listen((telemetry) {
      _latestPuckTelemetry = telemetry;
      _lastDataSync = DateTime.now();
      _syncStatus = 'Live';
      _processPuckTelemetryForRisk(telemetry);
      notifyListeners();
    });

    // Subscribe to puck connection state
    _puckConnectionSubscription = _puckService.connectionStateStream.listen((state) {
      _isPuckConnected = state == PuckConnectionState.connected;
      notifyListeners();
    });

    // Subscribe to voice assistant phase changes
    _voicePhaseSubscription = _voiceAssistantService.phaseStream.listen((phase) {
      _voicePhase = phase;
      notifyListeners();
    });

    // Subscribe to voice responses for mood updates
    _voiceResponseSubscription = _voiceAssistantService.responseStream.listen((response) {
      _updateGwenMoodFromVoice(response);
    });

    // Subscribe to fall detection events
    _fallEventSubscription = _fallDetectionService.fallEventStream.listen((event) {
      if (event.isConfirmed) {
        _handleFallDetection(event);
      }
    });

    // Subscribe to SOS state changes
    _sosStateSubscription = _sosEscalationService.stateStream.listen((state) {
      _handleSosStateChange(state);
    });

    // Subscribe to reminder triggers
    _reminderTriggeredSubscription = _reminderService.reminderTriggeredStream.listen((reminder) {
      _handleReminderTrigger(reminder);
    });
  }

  // Process watch vitals for risk assessment
  void _processVitalsForRisk(NormalizedVitalsFrame vitals) {
    if (vitals.heartRate == null || vitals.spo2 == null) return;

    // Create input frame for risk engine
    final inputFrame = VitalsInputFrame(
      timestamp: vitals.timestamp,
      heartRate: vitals.heartRate!,
      spo2: vitals.spo2!,
      ambientTemp: _latestPuckTelemetry?.ambientTemp ?? 25.0,
      humidity: _latestPuckTelemetry?.ambientHumidity ?? 50.0,
      gasTrendRaw: _latestPuckTelemetry?.gasTrendRaw ?? 100,
      activityLevel: vitals.activityLevel.name.toUpperCase(),
    );

    _currentRiskAssessment = _riskEngine.evaluate(inputFrame);
    
    // Update voice assistant with new risk assessment
    _voiceAssistantService.setRiskAssessment(_currentRiskAssessment!);
    
    // Update reminder service with new risk tier
    _reminderService.setRiskTier(_currentRiskAssessment!.tier);
    
    // Update Gwen mood based on risk assessment
    _updateGwenMoodFromRisk();
  }

  // Process puck telemetry for risk assessment
  void _processPuckTelemetryForRisk(PuckTelemetryFrame telemetry) {
    if (_latestWatchVitals == null) return;

    final inputFrame = VitalsInputFrame(
      timestamp: telemetry.timestamp,
      heartRate: _latestWatchVitals!.heartRate ?? 75.0,
      spo2: _latestWatchVitals!.spo2 ?? 98.0,
      ambientTemp: telemetry.ambientTemp,
      humidity: telemetry.ambientHumidity,
      gasTrendRaw: telemetry.gasTrendRaw,
      activityLevel: _latestWatchVitals!.activityLevel.name.toUpperCase(),
    );

    _currentRiskAssessment = _riskEngine.evaluate(inputFrame);
    
    // Update voice assistant with new risk assessment
    _voiceAssistantService.setRiskAssessment(_currentRiskAssessment!);
    
    // Update reminder service with new risk tier
    _reminderService.setRiskTier(_currentRiskAssessment!.tier);
    
    // Update Gwen mood based on risk assessment
    _updateGwenMoodFromRisk();
    
    // Update puck LED/display mood
    _puckService.sendMood(_currentRiskAssessment!.gwenMood);
  }

  // Update Gwen mood from risk assessment
  void _updateGwenMoodFromRisk() {
    if (_currentRiskAssessment == null) return;
    
    _currentGwenMood = _resolveGwenMood(
      riskTier: _currentRiskAssessment!.tier,
      primaryRisk: _currentRiskAssessment!.primaryRisk,
      isVoiceActive: _voicePhase == VoicePhase.listening,
      isWatchConnected: _isWatchConnected,
      isPuckConnected: _isPuckConnected,
      isBatteryLow: false, // Would need battery monitoring
    );
    
    notifyListeners();
  }

  // Update Gwen mood from voice response
  void _updateGwenMoodFromVoice(VoiceResponse response) {
    _currentGwenMood = GwenMood.values.firstWhere(
      (mood) => mood.name == response.gwenMood,
      orElse: () => GwenMood.calm,
    );
    notifyListeners();
  }

  // Handle fall detection event
  void _handleFallDetection(FallEvent event) {
    // Auto-trigger SOS countdown
    final assessment = _currentRiskAssessment ?? RiskAssessmentOutput(
      tier: RiskTier.red,
      primaryRisk: PrimaryRisk.cardio,
      gwenMood: 'emergency',
      guidanceText: 'Fall detected. Please check on the user.',
      anomalyScore: 0.9,
      baselineStatus: BaselineStatus.personalized,
    );

    _sosEscalationService.startSosCountdown(
      message: 'Fall detected - automatic SOS',
      contacts: [], // Would need emergency contacts from user profile
      riskAssessment: assessment,
      fallEvent: event,
    );
  }

  // Handle SOS state changes
  void _handleSosStateChange(SosState state) {
    switch (state) {
      case SosState.countdown:
        _sosActive = true;
        _reminderService.setSosActive(true);
        break;
      case SosState.dispatched:
        _sosActive = true;
        _reminderService.setSosActive(true);
        // Update puck to emergency state
        _puckService.triggerAlert('RED');
        break;
      case SosState.cancelled:
      case SosState.resolved:
        _sosActive = false;
        _reminderService.setSosActive(false);
        _sosCountdown = 10;
        break;
      case SosState.idle:
        _sosActive = false;
        _reminderService.setSosActive(false);
        break;
    }
    notifyListeners();
  }

  // Handle reminder trigger
  void _handleReminderTrigger(GwenReminder reminder) {
    // Could trigger additional UI notifications or voice responses
    notifyListeners();
  }

  // Resolve Gwen mood (simplified version from animation module)
  GwenMood _resolveGwenMood({
    required RiskTier riskTier,
    required PrimaryRisk primaryRisk,
    required bool isVoiceActive,
    required bool isWatchConnected,
    required bool isPuckConnected,
    required bool isBatteryLow,
  }) {
    if (riskTier == RiskTier.red) {
      return GwenMood.emergency;
    }
    
    if (isVoiceActive) {
      return GwenMood.listening;
    }
    
    if (isBatteryLow) {
      return GwenMood.lowBattery;
    }
    
    if (!isWatchConnected && !isPuckConnected) {
      return GwenMood.searchingWatch;
    }
    
    if (riskTier == RiskTier.amber) {
      return GwenMood.worried;
    }
    
    return GwenMood.calm;
  }

  // AI Mode management
  void setAiMode(AiMode mode) {
    _aiMode = mode;
    _voiceAssistantService.setOnlineMode(mode == AiMode.grokOnline);
    notifyListeners();
  }

  void toggleGrokOptIn() {
    _grokOptIn = !_grokOptIn;
    if (_grokOptIn) {
      _aiMode = AiMode.grokOnline;
      _voiceAssistantService.setOnlineMode(true);
    } else {
      _aiMode = AiMode.qwenOffline;
      _voiceAssistantService.setOnlineMode(false);
    }
    notifyListeners();
  }

  // Privacy settings
  void toggleRawVitalsRetention() {
    _rawVitalsRetention = !_rawVitalsRetention;
    notifyListeners();
  }

  void toggleSosCloudBroadcast() {
    _sosCloudBroadcast = !_sosCloudBroadcast;
    notifyListeners();
  }

  // Connection management
  Future<void> connectWatch() async {
    if (_watchSyncService == null) return;
    
    try {
      await _watchSyncService.start();
      _isWatchConnected = true;
      notifyListeners();
    } catch (e) {
      _isWatchConnected = false;
      notifyListeners();
    }
  }

  Future<void> disconnectWatch() async {
    if (_watchSyncService == null) return;
    
    await _watchSyncService.stop();
    _isWatchConnected = false;
    _syncStatus = 'Disconnected';
    notifyListeners();
  }

  Future<void> connectPuck() async {
    try {
      await _puckService.connect();
      notifyListeners();
    } catch (e) {
      notifyListeners();
    }
  }

  Future<void> disconnectPuck() async {
    await _puckService.disconnect();
    notifyListeners();
  }

  // Switch between mock and real puck service
  void setPuckService(IPuckBridgeService service) {
    _puckConnectionSubscription?.cancel();
    _puckTelemetrySubscription?.cancel();
    
    _puckService = service;
    
    _initializeStreams();
    notifyListeners();
  }

  // SOS management
  void triggerSOS() {
    _sosEscalationService.startSosCountdown(
      message: 'Manual SOS activation',
      contacts: [], // Would need emergency contacts
      riskAssessment: _currentRiskAssessment ?? RiskAssessmentOutput(
        tier: RiskTier.red,
        primaryRisk: PrimaryRisk.none,
        gwenMood: 'emergency',
        guidanceText: 'Manual SOS triggered',
        anomalyScore: 0.9,
        baselineStatus: BaselineStatus.personalized,
      ),
    );
  }

  void cancelSOS() {
    _sosEscalationService.cancelSos();
  }

  // Voice assistant methods
  Future<void> startVoiceListening() async {
    await _voiceAssistantService.startListening();
  }

  Future<void> stopVoiceListening() async {
    await _voiceAssistantService.stopListening();
  }

  Future<void> askVoiceAssistant(String question) async {
    await _voiceAssistantService.ask(question);
  }

  // Community service methods
  Future<bool> callHelpline(String helplineId) async {
    return await _communityService.callHelpline(helplineId);
  }

  List<EmergencyHelpline> getHelplinesByCategory(String category) {
    return _communityService.getHelplinesByCategory(category);
  }

  List<ShelterLocation> getNearbyShelters(double latitude, double longitude, double radiusKm) {
    return _communityService.findNearbyShelters(latitude, longitude, radiusKm);
  }

  List<DisasterGuide> getGuidesByDisasterType(String disasterType) {
    return _communityService.getGuidesByDisasterType(disasterType);
  }

  // Reminder service methods
  Future<void> addReminder(GwenReminder reminder) async {
    await _reminderService.addReminder(reminder);
  }

  Future<void> completeReminder(String reminderId) async {
    await _reminderService.completeReminder(reminderId);
  }

  Future<void> createHydrationReminder() async {
    final reminder = _reminderService.createHydrationReminder();
    await _reminderService.addReminder(reminder);
  }

  Future<void> createRestReminder({int heartRate = 0}) async {
    final reminder = _reminderService.createRestReminder(heartRate: heartRate);
    await _reminderService.addReminder(reminder);
  }

  Future<void> createBaselineCalibrationReminder() async {
    final reminder = _reminderService.createBaselineCalibrationReminder();
    await _reminderService.addReminder(reminder);
  }

  // Mesh service methods
  Future<void> connectMesh() async {
    await _meshService.connect();
  }

  Future<void> disconnectMesh() async {
    await _meshService.disconnect();
  }

  Future<bool> broadcastMeshEmergency(String message) async {
    return await _meshService.broadcastEmergencyMessage(message);
  }

  // Onboarding management
  void setOnboardingStep(int step) {
    _onboardingStep = step;
    notifyListeners();
  }

  void completeOnboarding() {
    _hasCompletedOnboarding = true;
    _onboardingStep = 0;
    notifyListeners();
  }

  void resetOnboarding() {
    _hasCompletedOnboarding = false;
    _onboardingStep = 0;
    notifyListeners();
  }

  // Manual spot check trigger
  Future<void> triggerSpotCheck() async {
    if (_puckService is MockPuckService) {
      final mockPuck = _puckService as MockPuckService;
      // Simulate spot check data
      mockPuck.setEnvironmentalConditions(
        temp: 36.5,
        humidity: 60.0,
        gas: 120,
      );
    }
    
    // In real implementation, this would trigger spot check on physical puck
    await _puckService.sendMood('alert');
  }

  // Get formatted sync status
  String get formattedSyncStatus {
    if (_lastDataSync == null) return 'Disconnected';
    
    final diff = DateTime.now().difference(_lastDataSync!);
    if (diff.inSeconds < 30) return 'Live';
    if (diff.inMinutes < 1) return 'Cached 30s ago';
    if (diff.inMinutes < 5) return 'Cached ${diff.inMinutes}m ago';
    return 'Cached ${diff.inMinutes}m ago';
  }

  // Get risk color based on current assessment
  String get riskColor {
    if (_currentRiskAssessment == null) return '#00B4D8'; // Default teal
    
    switch (_currentRiskAssessment!.tier) {
      case RiskTier.green:
        return '#00B4D8'; // Teal
      case RiskTier.amber:
        return '#FFB703'; // Amber
      case RiskTier.red:
        return '#E63946'; // Red
    }
  }

  // Get risk text
  String get riskText {
    if (_currentRiskAssessment == null) return 'UNKNOWN';
    return _currentRiskAssessment!.tier.name.toUpperCase();
  }

  @override
  void dispose() {
    _watchVitalsSubscription?.cancel();
    _puckTelemetrySubscription?.cancel();
    _puckConnectionSubscription?.cancel();
    _voicePhaseSubscription?.cancel();
    _voiceResponseSubscription?.cancel();
    _fallEventSubscription?.cancel();
    _sosStateSubscription?.cancel();
    _reminderTriggeredSubscription?.cancel();
    _sosCountdownTimer?.cancel();
    _watchSyncService?.dispose();
    _mockWatchService.dispose();
    _voiceAssistantService.dispose();
    _fallDetectionService.dispose();
    _sosEscalationService.dispose();
    _sosOutboxQueue.dispose();
    _meshService.dispose();
    _communityService.dispose();
    _reminderService.dispose();
    if (_puckService is MockPuckService) {
      (_puckService as MockPuckService).dispose();
    }
    super.dispose();
  }
}

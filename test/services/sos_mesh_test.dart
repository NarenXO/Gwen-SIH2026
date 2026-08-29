import 'package:test/test.dart';
import 'package:gwen/services/sos/fall_detection_service.dart';
import 'package:gwen/services/sos/sos_escalation_service.dart';
import 'package:gwen/services/sos/sos_outbox_queue.dart';
import 'package:gwen/services/mesh/meshtastic_mesh_service.dart';
import 'package:gwen/backend/risk_engine/risk_models.dart';

void main() {
  group('Fall Detection Service Tests', () {
    test('Impact spike alone without stillness is ignored', () async {
      final service = FallDetectionService();
      final sensor = MockImuSensor();

      // Generate impact reading (like jumping)
      final impactReading = sensor.generateImpactReading(impactForce: 3.5);
      service.processImuReading(impactReading);

      // Generate continued activity (no stillness)
      for (int i = 0; i < 10; i++) {
        final activityReading = sensor.generateActivityReading();
        service.processImuReading(activityReading);
        await Future.delayed(const Duration(milliseconds: 100));
      }

      // Should not trigger fall event
      final events = <FallEvent>[];
      service.fallEventStream.listen(events.add);

      // Wait for stillness check to complete
      await Future.delayed(const Duration(seconds: 4));

      expect(events.isEmpty, true);
      expect(service.isMonitoringStillness, false);
    });

    test('Impact + stillness without HR change triggers precautionary fall', () async {
      final service = FallDetectionService();
      final sensor = MockImuSensor();

      service.updateHeartRate(75.0);

      // Generate impact
      final impactReading = sensor.generateImpactReading(impactForce: 3.5);
      service.processImuReading(impactReading);

      // Generate stillness readings
      for (int i = 0; i < 10; i++) {
        final stillnessReading = sensor.generateStillnessReading();
        service.processImuReading(stillnessReading);
        await Future.delayed(const Duration(milliseconds: 200));
      }

      // Keep HR stable (no significant change)
      service.updateHeartRate(76.0);

      final events = <FallEvent>[];
      service.fallEventStream.listen(events.add);

      // Wait for detection to complete
      await Future.delayed(const Duration(seconds: 4));

      expect(events.length, 1);
      expect(events.first.isConfirmed, false); // Precautionary, not confirmed
      expect(events.first.impactForce, greaterThan(3.0));
    });

    test('Impact + stillness + HR change triggers confirmed fall', () async {
      final service = FallDetectionService();
      final sensor = MockImuSensor();

      service.updateHeartRate(70.0);

      // Generate impact
      final impactReading = sensor.generateImpactReading(impactForce: 4.0);
      service.processImuReading(impactReading);

      // Generate stillness readings
      for (int i = 0; i < 10; i++) {
        final stillnessReading = sensor.generateStillnessReading();
        service.processImuReading(stillnessReading);
        await Future.delayed(const Duration(milliseconds: 200));
      }

      // Significant HR change (more than 15%)
      service.updateHeartRate(85.0); // 21% increase

      final events = <FallEvent>[];
      service.fallEventStream.listen(events.add);

      // Wait for detection to complete
      await Future.delayed(const Duration(seconds: 4));

      expect(events.length, 1);
      expect(events.first.isConfirmed, true);
      expect(events.first.heartRateChangePercent, greaterThan(15.0));
      expect(events.first.heartRateBefore, 70.0);
      expect(events.first.heartRateAfter, 85.0);
    });

    test('Running/jumping activity does not trigger false alarm', () async {
      final service = FallDetectionService();
      final sensor = MockImuSensor();

      service.updateHeartRate(140.0); // Elevated HR from running

      // Generate continuous activity readings
      for (int i = 0; i < 20; i++) {
        final activityReading = sensor.generateActivityReading();
        service.processImuReading(activityReading);
        await Future.delayed(const Duration(milliseconds: 100));
      }

      final events = <FallEvent>[];
      service.fallEventStream.listen(events.add);

      // Wait for any potential detection
      await Future.delayed(const Duration(seconds: 5));

      expect(events.isEmpty, true);
    });

    test('Fall confirmation can be cancelled by user', () async {
      final service = FallDetectionService(
        config: const FallDetectionConfig(
          confirmationTimeout: Duration(seconds: 2),
        ),
      );
      final sensor = MockImuSensor();

      service.updateHeartRate(70.0);

      // Trigger fall
      final impactReading = sensor.generateImpactReading(impactForce: 4.0);
      service.processImuReading(impactReading);

      for (int i = 0; i < 10; i++) {
        final stillnessReading = sensor.generateStillnessReading();
        service.processImuReading(stillnessReading);
        await Future.delayed(const Duration(milliseconds: 200));
      }

      service.updateHeartRate(85.0);

      final events = <FallEvent>[];
      service.fallEventStream.listen(events.add);

      await Future.delayed(const Duration(seconds: 1));

      // User cancels
      service.cancelFallConfirmation();

      await Future.delayed(const Duration(seconds: 2));

      // Should only have one event (the initial one)
      expect(events.length, 1);
      expect(service.isMonitoringStillness, false);
    });

    test('Manual fall trigger for testing', () {
      final service = FallDetectionService();

      final events = <FallEvent>[];
      service.fallEventStream.listen(events.add);

      service.triggerManualFall();

      expect(events.length, 1);
      expect(events.first.isConfirmed, true);
    });

    test('Custom configuration parameters', () {
      final customConfig = FallDetectionConfig(
        impactThreshold: 2.5,
        stillnessThreshold: 0.15,
        stillnessDuration: const Duration(seconds: 5),
        heartRateChangeThreshold: 20.0,
      );

      final service = FallDetectionService(config: customConfig);

      expect(service.config.impactThreshold, 2.5);
      expect(service.config.stillnessThreshold, 0.15);
      expect(service.config.stillnessDuration, const Duration(seconds: 5));
      expect(service.config.heartRateChangeThreshold, 20.0);
    });
  });

  group('SOS Escalation Service Tests', () {
    test('SOS countdown starts and transitions to dispatched', () async {
      final mockSms = MockSmsService();
      final mockMesh = MockMeshtasticService();
      final mockQueue = MockSosOutboxQueue();

      final service = SosEscalationService(
        smsService: mockSms,
        outboxQueue: mockQueue,
        meshService: mockMesh,
        countdownDuration: const Duration(seconds: 1),
      );

      final states = <SosState>[];
      service.stateStream.listen(states.add);

      final contacts = [
        EmergencyContact(name: 'John', phoneNumber: '+1234567890'),
      ];

      final assessment = RiskAssessmentOutput(
        tier: RiskTier.red,
        primaryRisk: PrimaryRisk.respiratory,
        gwenMood: 'emergency',
        guidanceText: 'Emergency situation',
        anomalyScore: 0.9,
        baselineStatus: BaselineStatus.personalized,
      );

      await service.startSosCountdown(
        message: 'Help me',
        contacts: contacts,
        riskAssessment: assessment,
      );

      expect(states.contains(SosState.countdown), true);

      // Wait for countdown to complete
      await Future.delayed(const Duration(seconds: 2));

      expect(states.contains(SosState.dispatched), true);
      expect(service.currentState, SosState.dispatched);
    });

    test('SOS countdown can be cancelled', () async {
      final mockSms = MockSmsService();
      final mockMesh = MockMeshtasticService();
      final mockQueue = MockSosOutboxQueue();

      final service = SosEscalationService(
        smsService: mockSms,
        outboxQueue: mockQueue,
        meshService: mockMesh,
        countdownDuration: const Duration(seconds: 5),
      );

      final states = <SosState>[];
      service.stateStream.listen(states.add);

      final contacts = [
        EmergencyContact(name: 'John', phoneNumber: '+1234567890'),
      ];

      final assessment = RiskAssessmentOutput(
        tier: RiskTier.amber,
        primaryRisk: PrimaryRisk.heatStress,
        gwenMood: 'worried',
        guidanceText: 'Heat stress detected',
        anomalyScore: 0.7,
        baselineStatus: BaselineStatus.personalized,
      );

      await service.startSosCountdown(
        message: 'Help me',
        contacts: contacts,
        riskAssessment: assessment,
      );

      await Future.delayed(const Duration(milliseconds: 100));

      service.cancelSos();

      expect(states.contains(SosState.cancelled), true);
      expect(service.currentState, SosState.cancelled);
    });

    test('Immediate dispatch skips countdown', () async {
      final mockSms = MockSmsService();
      final mockMesh = MockMeshtasticService();
      final mockQueue = MockSosOutboxQueue();

      final service = SosEscalationService(
        smsService: mockSms,
        outboxQueue: mockQueue,
        meshService: mockMesh,
      );

      final states = <SosState>[];
      service.stateStream.listen(states.add);

      final contacts = [
        EmergencyContact(name: 'Jane', phoneNumber: '+0987654321'),
      ];

      final assessment = RiskAssessmentOutput(
        tier: RiskTier.red,
        primaryRisk: PrimaryRisk.cardio,
        gwenMood: 'emergency',
        guidanceText: 'Cardio emergency',
        anomalyScore: 0.95,
        baselineStatus: BaselineStatus.personalized,
      );

      await service.dispatchImmediateSos(
        message: 'Emergency now',
        contacts: contacts,
        riskAssessment: assessment,
      );

      expect(states.contains(SosState.countdown), false);
      expect(states.contains(SosState.dispatched), true);
    });

    test('Cellular SMS sent when connectivity available', () async {
      final mockSms = MockSmsService(hasConnectivity: true);
      final mockMesh = MockMeshtasticService();
      final mockQueue = MockSosOutboxQueue();

      final service = SosEscalationService(
        smsService: mockSms,
        outboxQueue: mockQueue,
        meshService: mockMesh,
        countdownDuration: const Duration(seconds: 1),
      );

      final contacts = [
        EmergencyContact(name: 'Bob', phoneNumber: '+1111111111'),
      ];

      final assessment = RiskAssessmentOutput(
        tier: RiskTier.red,
        primaryRisk: PrimaryRisk.respiratory,
        gwenMood: 'emergency',
        guidanceText: 'Emergency',
        anomalyScore: 0.9,
        baselineStatus: BaselineStatus.personalized,
      );

      await service.dispatchImmediateSos(
        message: 'SOS',
        contacts: contacts,
        riskAssessment: assessment,
      );

      expect(mockSms.sentMessages.length, 1);
      expect(mockSms.sentMessages.first.contains('+1111111111'), true);
    });

    test('Mesh broadcast always attempted alongside SMS', () async {
      final mockSms = MockSmsService();
      final mockMesh = MockMeshtasticService();
      final mockQueue = MockSosOutboxQueue();

      final service = SosEscalationService(
        smsService: mockSms,
        outboxQueue: mockQueue,
        meshService: mockMesh,
        countdownDuration: const Duration(seconds: 1),
      );

      final contacts = [
        EmergencyContact(name: 'Alice', phoneNumber: '+2222222222'),
      ];

      final assessment = RiskAssessmentOutput(
        tier: RiskTier.red,
        primaryRisk: PrimaryRisk.respiratory,
        gwenMood: 'emergency',
        guidanceText: 'Emergency',
        anomalyScore: 0.9,
        baselineStatus: BaselineStatus.personalized,
      );

      await service.dispatchImmediateSos(
        message: 'SOS',
        contacts: contacts,
        riskAssessment: assessment,
      );

      expect(mockMesh.sentMessages.length, 1);
      expect(mockMesh.sentMessages.first.isEmergency, true);
    });

    test('SOS payload includes fall event data', () async {
      final mockSms = MockSmsService();
      final mockMesh = MockMeshtasticService();
      final mockQueue = MockSosOutboxQueue();

      final service = SosEscalationService(
        smsService: mockSms,
        outboxQueue: mockQueue,
        meshService: mockMesh,
        countdownDuration: const Duration(seconds: 1),
      );

      final contacts = [
        EmergencyContact(name: 'Charlie', phoneNumber: '+3333333333'),
      ];

      final assessment = RiskAssessmentOutput(
        tier: RiskTier.red,
        primaryRisk: PrimaryRisk.respiratory,
        gwenMood: 'emergency',
        guidanceText: 'Emergency',
        anomalyScore: 0.9,
        baselineStatus: BaselineStatus.personalized,
      );

      final fallEvent = FallEvent(
        detectedAt: DateTime.now(),
        impactForce: 4.5,
        heartRateBefore: 70.0,
        heartRateAfter: 90.0,
        heartRateChangePercent: 28.6,
        stillnessDuration: const Duration(seconds: 5),
        isConfirmed: true,
      );

      await service.dispatchImmediateSos(
        message: 'Fall detected',
        contacts: contacts,
        riskAssessment: assessment,
        fallEvent: fallEvent,
      );

      expect(service.currentPayload?.fallEvent, isNotNull);
      expect(service.currentPayload?.fallEvent?.impactForce, 4.5);
    });

    test('SOS can be marked as resolved', () async {
      final mockSms = MockSmsService();
      final mockMesh = MockMeshtasticService();
      final mockQueue = MockSosOutboxQueue();

      final service = SosEscalationService(
        smsService: mockSms,
        outboxQueue: mockQueue,
        meshService: mockMesh,
        countdownDuration: const Duration(seconds: 1),
      );

      final contacts = [
        EmergencyContact(name: 'Dave', phoneNumber: '+4444444444'),
      ];

      final assessment = RiskAssessmentOutput(
        tier: RiskTier.red,
        primaryRisk: PrimaryRisk.respiratory,
        gwenMood: 'emergency',
        guidanceText: 'Emergency',
        anomalyScore: 0.9,
        baselineStatus: BaselineStatus.personalized,
      );

      await service.dispatchImmediateSos(
        message: 'SOS',
        contacts: contacts,
        riskAssessment: assessment,
      );

      await Future.delayed(const Duration(seconds: 2));

      service.resolveSos();

      expect(service.currentState, SosState.resolved);
      expect(service.currentPayload, isNull);
    });
  });

  group('SOS Outbox Queue Tests', () {
    test('Payload is enqueued when cellular unavailable', () async {
      final mockConnectivity = MockConnectivityMonitor(initiallyConnected: false);
      final mockSms = MockSmsService();

      final queue = SosOutboxQueue(
        connectivityMonitor: mockConnectivity,
        smsService: mockSms,
      );

      final position = Position(
        latitude: 37.7749,
        longitude: -122.4194,
        timestamp: DateTime.now(),
        accuracy: 10.0,
      );

      final payload = SosPayload(
        id: 'test-sos-1',
        timestamp: DateTime.now(),
        location: position,
        riskTier: 'RED',
        primaryRisk: 'Respiratory Risk',
        guidanceText: 'Emergency',
        message: 'Help',
        contacts: [
          EmergencyContact(name: 'Test', phoneNumber: '+5555555555'),
        ],
      );

      await queue.enqueuePayload(payload);

      expect(queue.queueSize, 1);
      expect(queue.queue.first.payload.id, 'test-sos-1');
    });

    test('Messages are retried when connectivity restored', () async {
      final mockConnectivity = MockConnectivityMonitor(initiallyConnected: false);
      final mockSms = MockSmsService();

      final queue = SosOutboxQueue(
        connectivityMonitor: mockConnectivity,
        smsService: mockSms,
      );

      final position = Position(
        latitude: 37.7749,
        longitude: -122.4194,
        timestamp: DateTime.now(),
        accuracy: 10.0,
      );

      final payload = SosPayload(
        id: 'test-sos-2',
        timestamp: DateTime.now(),
        location: position,
        riskTier: 'RED',
        primaryRisk: 'Respiratory Risk',
        guidanceText: 'Emergency',
        message: 'Help',
        contacts: [
          EmergencyContact(name: 'Test', phoneNumber: '+6666666666'),
        ],
      );

      await queue.enqueuePayload(payload);

      // Restore connectivity
      mockConnectivity.setConnectivity(true);
      await Future.delayed(const Duration(seconds: 1));

      // Trigger manual retry
      await queue.retryNow();

      expect(mockSms.sentMessages.length, 1);
      expect(queue.queueSize, 0); // Should be removed after successful send
    });

    test('Failed messages are retried up to max limit', () async {
      final mockConnectivity = MockConnectivityMonitor(initiallyConnected: true);
      final mockSms = MockSmsService()..setConnectivity(false); // SMS will fail

      final queue = SosOutboxQueue(
        connectivityMonitor: mockConnectivity,
        smsService: mockSms,
        config: const OutboxQueueConfig(
          maxRetries: 3,
          retryInterval: Duration(milliseconds: 100),
        ),
      );

      final position = Position(
        latitude: 37.7749,
        longitude: -122.4194,
        timestamp: DateTime.now(),
        accuracy: 10.0,
      );

      final payload = SosPayload(
        id: 'test-sos-3',
        timestamp: DateTime.now(),
        location: position,
        riskTier: 'RED',
        primaryRisk: 'Respiratory Risk',
        guidanceText: 'Emergency',
        message: 'Help',
        contacts: [
          EmergencyContact(name: 'Test', phoneNumber: '+7777777777'),
        ],
      );

      await queue.enqueuePayload(payload);

      // Wait for retries
      await Future.delayed(const Duration(seconds: 1));

      // After max retries, message should be removed
      expect(queue.queueSize, 0);
    });

    test('Queue respects maximum size limit', () async {
      final mockConnectivity = MockConnectivityMonitor(initiallyConnected: false);
      final mockSms = MockSmsService();

      final queue = SosOutboxQueue(
        connectivityMonitor: mockConnectivity,
        smsService: mockSms,
        config: const OutboxQueueConfig(
          maxQueueSize: 3,
        ),
      );

      final position = Position(
        latitude: 37.7749,
        longitude: -122.4194,
        timestamp: DateTime.now(),
        accuracy: 10.0,
      );

      // Add more messages than max queue size
      for (int i = 0; i < 5; i++) {
        final payload = SosPayload(
          id: 'test-sos-$i',
          timestamp: DateTime.now(),
          location: position,
          riskTier: 'RED',
          primaryRisk: 'Respiratory Risk',
          guidanceText: 'Emergency',
          message: 'Help',
          contacts: [
            EmergencyContact(name: 'Test', phoneNumber: '+8888888888'),
          ],
        );
        await queue.enqueuePayload(payload);
      }

      expect(queue.queueSize, 3); // Should be limited to max size
    });

    test('Queue statistics are calculated correctly', () async {
      final mockConnectivity = MockConnectivityMonitor(initiallyConnected: false);
      final mockSms = MockSmsService();

      final queue = SosOutboxQueue(
        connectivityMonitor: mockConnectivity,
        smsService: mockSms,
      );

      final position = Position(
        latitude: 37.7749,
        longitude: -122.4194,
        timestamp: DateTime.now(),
        accuracy: 10.0,
      );

      await queue.enqueuePayload(SosPayload(
        id: 'test-1',
        timestamp: DateTime.now(),
        location: position,
        riskTier: 'RED',
        primaryRisk: 'Respiratory Risk',
        guidanceText: 'Emergency',
        message: 'Help',
        contacts: [
          EmergencyContact(name: 'Test', phoneNumber: '+9999999999'),
        ],
      ));

      final stats = queue.getStatistics();

      expect(stats['queue_size'], 1);
      expect(stats['max_queue_size'], 50);
      expect(stats['total_retries'], 0);
    });

    test('Individual messages can be removed', () async {
      final mockConnectivity = MockConnectivityMonitor(initiallyConnected: false);
      final mockSms = MockSmsService();

      final queue = SosOutboxQueue(
        connectivityMonitor: mockConnectivity,
        smsService: mockSms,
      );

      final position = Position(
        latitude: 37.7749,
        longitude: -122.4194,
        timestamp: DateTime.now(),
        accuracy: 10.0,
      );

      final payload = SosPayload(
        id: 'test-remove',
        timestamp: DateTime.now(),
        location: position,
        riskTier: 'RED',
        primaryRisk: 'Respiratory Risk',
        guidanceText: 'Emergency',
        message: 'Help',
        contacts: [
          EmergencyContact(name: 'Test', phoneNumber: '+0000000000'),
        ],
      );

      await queue.enqueuePayload(payload);
      expect(queue.queueSize, 1);

      await queue.removeMessage('test-remove');
      expect(queue.queueSize, 0);
    });
  });

  group('Meshtastic Mesh Service Tests', () {
    test('Mesh service connects and discovers nodes', () async {
      final service = MockMeshtasticService();

      expect(service.isConnected, false);

      await service.connect();

      expect(service.isConnected, true);
      expect(service.localNode, isNotNull);
      expect(service.localNode?.nodeId, 'MOCK-NODE');
    });

    test('Emergency message is broadcast to mesh', () async {
      final service = MockMeshtasticService();
      await service.connect();

      final success = await service.broadcastEmergencyMessage('SOS: Help needed');

      expect(success, true);
      expect(service.sentMessages.length, 1);
      expect(service.sentMessages.first.isEmergency, true);
      expect(service.sentMessages.first.content, contains('SOS'));
    });

    test('Direct message can be sent to specific node', () async {
      final service = MockMeshtasticService();
      await service.connect();

      final success = await service.sendDirectMessage('NODE-001', 'Hello');

      expect(success, true);
      expect(service.sentMessages.length, 1);
      expect(service.sentMessages.first.messageType, 'direct');
    });

    test('Channel message is broadcast to all nodes', () async {
      final service = MockMeshtasticService();
      await service.connect();

      final success = await service.sendChannelMessage('community', 'Community announcement');

      expect(success, true);
      expect(service.sentMessages.length, 1);
      expect(service.sentMessages.first.messageType, 'channel');
    });

    test('Nearby nodes stream emits updates', () async {
      final service = MockMeshtasticService();
      await service.connect();

      final nodesList = <List<MeshNode>>[];
      service.nearbyNodesStream.listen(nodesList.add);

      // Add simulated node
      service.addSimulatedNode(MeshNode(
        nodeId: 'TEST-NODE',
        nodeName: 'Test Node',
        lastSeen: DateTime.now(),
        batteryLevel: 90,
      ));

      await Future.delayed(const Duration(milliseconds: 100));

      expect(nodesList.isNotEmpty, true);
      expect(nodesList.last.any((node) => node.nodeId == 'TEST-NODE'), true);
    });

    test('Messages can be received via stream', () async {
      final service = MockMeshtasticService();
      await service.connect();

      final messages = <MeshMessage>[];
      service.messageStream.listen(messages.add);

      final testMessage = MeshMessage(
        messageId: 'test-msg',
        senderNodeId: 'SENDER-NODE',
        senderName: 'Sender',
        content: 'Test message',
        timestamp: DateTime.now(),
      );

      service.simulateReceivedMessage(testMessage);

      await Future.delayed(const Duration(milliseconds: 100));

      expect(messages.length, 1);
      expect(messages.first.content, 'Test message');
    });

    test('Mesh node distance calculation works', () async {
      final node = MeshNode(
        nodeId: 'TEST',
        nodeName: 'Test',
        latitude: 37.7749,
        longitude: -122.4194,
        lastSeen: DateTime.now(),
      );

      // Test nearby detection
      expect(node.isNearby(37.7750, -122.4180), true); // ~200m away
      expect(node.isNearby(37.7849, -122.4094), false); // ~1.5km away
    });

    test('Mesh service disconnects properly', () async {
      final service = MockMeshtasticService();
      await service.connect();

      expect(service.isConnected, true);

      await service.disconnect();

      expect(service.isConnected, false);
      expect(service.localNode, isNull);
      expect(service.nearbyNodes.isEmpty, true);
    });

    test('Mesh node serialization and deserialization', () {
      final originalNode = MeshNode(
        nodeId: 'SERIAL-TEST',
        nodeName: 'Serialization Test',
        latitude: 37.7749,
        longitude: -122.4194,
        lastSeen: DateTime.now(),
        batteryLevel: 85,
        hopCount: 2,
        riskTier: 'AMBER',
      );

      final json = originalNode.toJson();
      final deserializedNode = MeshNode.fromJson(json);

      expect(deserializedNode.nodeId, originalNode.nodeId);
      expect(deserializedNode.nodeName, originalNode.nodeName);
      expect(deserializedNode.latitude, originalNode.latitude);
      expect(deserializedNode.longitude, originalNode.longitude);
      expect(deserializedNode.batteryLevel, originalNode.batteryLevel);
      expect(deserializedNode.hopCount, originalNode.hopCount);
      expect(deserializedNode.riskTier, originalNode.riskTier);
    });

    test('Mesh message serialization and deserialization', () {
      final originalMessage = MeshMessage(
        messageId: 'MSG-TEST',
        senderNodeId: 'SENDER-1',
        senderName: 'Sender One',
        content: 'Test content',
        timestamp: DateTime.now(),
        hopCount: 3,
        messageType: 'emergency',
        metadata: {'priority': 'high'},
      );

      final json = originalMessage.toJson();
      final deserializedMessage = MeshMessage.fromJson(json);

      expect(deserializedMessage.messageId, originalMessage.messageId);
      expect(deserializedMessage.senderNodeId, originalMessage.senderNodeId);
      expect(deserializedMessage.content, originalMessage.content);
      expect(deserializedMessage.hopCount, originalMessage.hopCount);
      expect(deserializedMessage.messageType, originalMessage.messageType);
      expect(deserializedMessage.metadata, originalMessage.metadata);
    });
  });

  group('Integration Tests', () {
    test('Complete fall detection to SOS dispatch flow', () async {
      final fallService = FallDetectionService(
        config: const FallDetectionConfig(
          confirmationTimeout: Duration(seconds: 1),
        ),
      );
      final mockSms = MockSmsService();
      final mockMesh = MockMeshtasticService();
      final mockQueue = MockSosOutboxQueue();

      final sosService = SosEscalationService(
        smsService: mockSms,
        outboxQueue: mockQueue,
        meshService: mockMesh,
        countdownDuration: const Duration(seconds: 1),
      );

      // Simulate fall
      fallService.triggerManualFall();

      final fallEvents = <FallEvent>[];
      fallService.fallEventStream.listen((event) {
        fallEvents.add(event);
        // Auto-trigger SOS on fall detection
        if (event.isConfirmed) {
          final assessment = RiskAssessmentOutput(
            tier: RiskTier.red,
            primaryRisk: PrimaryRisk.respiratory,
            gwenMood: 'emergency',
            guidanceText: 'Fall detected',
            anomalyScore: 0.9,
            baselineStatus: BaselineStatus.personalized,
          );

          sosService.dispatchImmediateSos(
            message: 'Fall detected - need help',
            contacts: [
              EmergencyContact(name: 'Emergency', phoneNumber: '+911'),
            ],
            riskAssessment: assessment,
            fallEvent: event,
          );
        }
      });

      await Future.delayed(const Duration(seconds: 3));

      expect(fallEvents.length, 1);
      expect(sosService.currentState, SosState.dispatched);
      expect(mockSms.sentMessages.length, 1);
      expect(mockMesh.sentMessages.length, 1);
    });

    test('Offline SOS with queue and retry on connectivity restore', () async {
      final mockConnectivity = MockConnectivityMonitor(initiallyConnected: false);
      final mockSms = MockSmsService();
      final mockMesh = MockMeshtasticService();

      final queue = SosOutboxQueue(
        connectivityMonitor: mockConnectivity,
        smsService: mockSms,
      );

      final sosService = SosEscalationService(
        smsService: mockSms,
        outboxQueue: queue,
        meshService: mockMesh,
        countdownDuration: const Duration(milliseconds: 100),
      );

      final contacts = [
        EmergencyContact(name: 'Test', phoneNumber: '+1234567890'),
      ];

      final assessment = RiskAssessmentOutput(
        tier: RiskTier.red,
        primaryRisk: PrimaryRisk.respiratory,
        gwenMood: 'emergency',
        guidanceText: 'Emergency',
        anomalyScore: 0.9,
        baselineStatus: BaselineStatus.personalized,
      );

      // Dispatch SOS while offline
      await sosService.dispatchImmediateSos(
        message: 'Offline SOS',
        contacts: contacts,
        riskAssessment: assessment,
      );

      expect(queue.queueSize, 1); // Should be queued
      expect(mockSms.sentMessages.length, 0); // No SMS sent yet

      // Restore connectivity
      mockConnectivity.setConnectivity(true);
      await Future.delayed(const Duration(milliseconds: 500));

      // Trigger retry
      await queue.retryNow();

      expect(mockSms.sentMessages.length, 1); // SMS should be sent now
      expect(queue.queueSize, 0); // Queue should be empty
    });
  });
}

/// Mock outbox queue for testing
class MockSosOutboxQueue {
  final List<SosPayload> _queuedPayloads = [];

  Future<void> enqueuePayload(SosPayload payload) async {
    _queuedPayloads.add(payload);
  }

  int get queueSize => _queuedPayloads.length;

  Future<void> retryNow() async {
    // Simulate retry processing
    for (final payload in _queuedPayloads) {
      _queuedPayloads.remove(payload);
      break; // Process one at a time for testing
    }
  }

  void clear() {
    _queuedPayloads.clear();
  }
}

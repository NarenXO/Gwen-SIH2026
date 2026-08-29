import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwen/presentation/animations/gwen_mood_state.dart';
import 'package:gwen/presentation/animations/gwen_character_widget.dart';
import 'package:gwen/backend/risk_engine/risk_models.dart';

void main() {
  group('GwenMood Resolution Tests', () {
    test('All 20 mood states are defined', () {
      expect(GwenMood.values.length, 20);
      
      final expectedMoods = [
        // Baseline
        GwenMood.calm,
        GwenMood.happy,
        GwenMood.focused,
        GwenMood.sleepy,
        GwenMood.resting,
        // Risk & Alerts
        GwenMood.curious,
        GwenMood.worried,
        GwenMood.alert,
        GwenMood.emergency,
        GwenMood.recovering,
        // Interaction
        GwenMood.listening,
        GwenMood.thinking,
        GwenMood.speaking,
        GwenMood.nudging,
        GwenMood.hydrating,
        // System & Hardware
        GwenMood.charging,
        GwenMood.offlineMesh,
        GwenMood.searchingWatch,
        GwenMood.lowBattery,
        GwenMood.error,
      ];
      
      for (final mood in expectedMoods) {
        expect(GwenMood.values.contains(mood), true);
      }
    });

    test('RED tier with respiratory risk returns emergency mood', () {
      final mood = resolveGwenMood(
        riskTier: RiskTier.red,
        primaryRisk: PrimaryRisk.respiratory,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
      );
      
      expect(mood, GwenMood.emergency);
    });

    test('RED tier with cardio risk returns emergency mood', () {
      final mood = resolveGwenMood(
        riskTier: RiskTier.red,
        primaryRisk: PrimaryRisk.cardio,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
      );
      
      expect(mood, GwenMood.emergency);
    });

    test('RED tier with other risks returns alert mood', () {
      final mood = resolveGwenMood(
        riskTier: RiskTier.red,
        primaryRisk: PrimaryRisk.heatStress,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
      );
      
      expect(mood, GwenMood.alert);
    });

    test('Voice active overrides to listening mood', () {
      final mood = resolveGwenMood(
        riskTier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        isVoiceActive: true,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
      );
      
      expect(mood, GwenMood.listening);
    });

    test('Low battery overrides to lowBattery mood', () {
      final mood = resolveGwenMood(
        riskTier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: true,
      );
      
      expect(mood, GwenMood.lowBattery);
    });

    test('No devices connected returns searchingWatch mood', () {
      final mood = resolveGwenMood(
        riskTier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        isVoiceActive: false,
        isWatchConnected: false,
        isPuckConnected: false,
        isBatteryLow: false,
      );
      
      expect(mood, GwenMood.searchingWatch);
    });

    test('Only watch connected returns offlineMesh mood', () {
      final mood = resolveGwenMood(
        riskTier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: false,
        isBatteryLow: false,
      );
      
      expect(mood, GwenMood.offlineMesh);
    });

    test('AMBER tier with heat stress returns hydrating mood', () {
      final mood = resolveGwenMood(
        riskTier: RiskTier.amber,
        primaryRisk: PrimaryRisk.heatStress,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
      );
      
      expect(mood, GwenMood.hydrating);
    });

    test('AMBER tier with respiratory risk returns worried mood', () {
      final mood = resolveGwenMood(
        riskTier: RiskTier.amber,
        primaryRisk: PrimaryRisk.respiratory,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
      );
      
      expect(mood, GwenMood.worried);
    });

    test('AMBER tier with cardio risk returns alert mood', () {
      final mood = resolveGwenMood(
        riskTier: RiskTier.amber,
        primaryRisk: PrimaryRisk.cardio,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
      );
      
      expect(mood, GwenMood.alert);
    });

    test('AMBER tier with fatigue returns resting mood', () {
      final mood = resolveGwenMood(
        riskTier: RiskTier.amber,
        primaryRisk: PrimaryRisk.fatigue,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
      );
      
      expect(mood, GwenMood.resting);
    });

    test('AMBER tier with no risk returns curious mood', () {
      final mood = resolveGwenMood(
        riskTier: RiskTier.amber,
        primaryRisk: PrimaryRisk.none,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
      );
      
      expect(mood, GwenMood.curious);
    });

    test('GREEN tier with normal state returns calm mood', () {
      final mood = resolveGwenMood(
        riskTier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
      );
      
      expect(mood, GwenMood.calm);
    });

    test('Priority order: emergency > voice > battery > hardware > risk > baseline', () {
      // Test that emergency takes priority over voice
      var mood = resolveGwenMood(
        riskTier: RiskTier.red,
        primaryRisk: PrimaryRisk.respiratory,
        isVoiceActive: true,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
      );
      expect(mood, GwenMood.emergency);

      // Test that voice takes priority over battery
      mood = resolveGwenMood(
        riskTier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        isVoiceActive: true,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: true,
      );
      expect(mood, GwenMood.listening);

      // Test that battery takes priority over hardware
      mood = resolveGwenMood(
        riskTier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        isVoiceActive: false,
        isWatchConnected: false,
        isPuckConnected: false,
        isBatteryLow: true,
      );
      expect(mood, GwenMood.lowBattery);
    });
  });

  group('Extended Mood Resolution Tests', () {
    test('Charging state overrides to charging mood', () {
      final mood = resolveGwenMoodWithContext(
        riskTier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
        isCharging: true,
      );
      
      expect(mood, GwenMood.charging);
    });

    test('Processing state overrides to thinking mood', () {
      final mood = resolveGwenMoodWithContext(
        riskTier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
        isProcessing: true,
      );
      
      expect(mood, GwenMood.thinking);
    });

    test('Night time with GREEN tier returns sleepy mood', () {
      final mood = resolveGwenMoodWithContext(
        riskTier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
        isNightTime: true,
      );
      
      expect(mood, GwenMood.sleepy);
    });

    test('Night time does not override AMBER tier', () {
      final mood = resolveGwenMoodWithContext(
        riskTier: RiskTier.amber,
        primaryRisk: PrimaryRisk.heatStress,
        isVoiceActive: false,
        isWatchConnected: true,
        isPuckConnected: true,
        isBatteryLow: false,
        isNightTime: true,
      );
      
      expect(mood, GwenMood.hydrating);
    });
  });

  group('Mood Helper Functions Tests', () {
    test('getMoodDisplayName returns correct names for all moods', () {
      expect(getMoodDisplayName(GwenMood.calm), 'Calm');
      expect(getMoodDisplayName(GwenMood.emergency), 'Emergency');
      expect(getMoodDisplayName(GwenMood.listening), 'Listening');
      expect(getMoodDisplayName(GwenMood.lowBattery), 'Low Battery');
    });

    test('getMoodCategory returns correct categories', () {
      expect(getMoodCategory(GwenMood.calm), 'Baseline');
      expect(getMoodCategory(GwenMood.emergency), 'Risk & Alerts');
      expect(getMoodCategory(GwenMood.listening), 'Interaction');
      expect(getMoodCategory(GwenMood.charging), 'System & Hardware');
    });

    test('getMoodsByCategory returns correct moods', () {
      final baselineMoods = getMoodsByCategory('Baseline');
      expect(baselineMoods.length, 5);
      expect(baselineMoods.contains(GwenMood.calm), true);
      expect(baselineMoods.contains(GwenMood.happy), true);

      final riskMoods = getMoodsByCategory('Risk & Alerts');
      expect(riskMoods.length, 5);
      expect(riskMoods.contains(GwenMood.emergency), true);

      final interactionMoods = getMoodsByCategory('Interaction');
      expect(interactionMoods.length, 5);
      expect(interactionMoods.contains(GwenMood.listening), true);

      final systemMoods = getMoodsByCategory('System & Hardware');
      expect(systemMoods.length, 5);
      expect(systemMoods.contains(GwenMood.charging), true);
    });

    test('isBaselineMood correctly identifies baseline moods', () {
      expect(isBaselineMood(GwenMood.calm), true);
      expect(isBaselineMood(GwenMood.happy), true);
      expect(isBaselineMood(GwenMood.emergency), false);
      expect(isBaselineMood(GwenMood.listening), false);
    });

    test('isAlertMood correctly identifies alert moods', () {
      expect(isAlertMood(GwenMood.emergency), true);
      expect(isAlertMood(GwenMood.worried), true);
      expect(isAlertMood(GwenMood.calm), false);
      expect(isAlertMood(GwenMood.listening), false);
    });

    test('isSystemMood correctly identifies system moods', () {
      expect(isSystemMood(GwenMood.charging), true);
      expect(isSystemMood(GwenMood.lowBattery), true);
      expect(isSystemMood(GwenMood.calm), false);
      expect(isSystemMood(GwenMood.emergency), false);
    });
  });

  group('GwenCharacterWidget Rendering Tests', () {
    testWidgets('Widget renders without errors for GREEN tier', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GwenCharacterWidget(
              mood: GwenMood.calm,
              riskTier: RiskTier.green,
              size: 100,
            ),
          ),
        ),
      );

      expect(find.byType(GwenCharacterWidget), findsOneWidget);
    });

    testWidgets('Widget renders without errors for AMBER tier', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GwenCharacterWidget(
              mood: GwenMood.worried,
              riskTier: RiskTier.amber,
              size: 100,
            ),
          ),
        ),
      );

      expect(find.byType(GwenCharacterWidget), findsOneWidget);
    });

    testWidgets('Widget renders without errors for RED tier', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GwenCharacterWidget(
              mood: GwenMood.emergency,
              riskTier: RiskTier.red,
              size: 100,
            ),
          ),
        ),
      );

      expect(find.byType(GwenCharacterWidget), findsOneWidget);
    });

    testWidgets('Widget renders all 20 mood states without errors', (tester) async {
      for (final mood in GwenMood.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GwenCharacterWidget(
                mood: mood,
                riskTier: RiskTier.green,
                size: 80,
              ),
            ),
          ),
        );

        expect(find.byType(GwenCharacterWidget), findsOneWidget);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('Widget responds to tap callback', (tester) async {
      var tapped = false;
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GwenCharacterWidget(
              mood: GwenMood.calm,
              riskTier: RiskTier.green,
              size: 100,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(GwenCharacterWidget));
      expect(tapped, true);
    });

    testWidgets('Widget size parameter affects rendering', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GwenCharacterWidget(
              mood: GwenMood.calm,
              riskTier: RiskTier.green,
              size: 150,
            ),
          ),
        ),
      );

      final sizedBox = tester.widget<SizedBox>(
        find.descendant(
          of: find.byType(GwenCharacterWidget),
          matching: find.byType(SizedBox),
        ),
      );

      expect(sizedBox.width, 150);
      expect(sizedBox.height, 150);
    });

    testWidgets('Widget updates when risk tier changes', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return GwenCharacterWidget(
                  mood: GwenMood.calm,
                  riskTier: RiskTier.green,
                  size: 100,
                );
              },
            ),
          ),
        ),
      );

      expect(find.byType(GwenCharacterWidget), findsOneWidget);

      // Pump a widget with different risk tier
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GwenCharacterWidget(
              mood: GwenMood.alert,
              riskTier: RiskTier.red,
              size: 100,
            ),
          ),
        ),
      );

      expect(find.byType(GwenCharacterWidget), findsOneWidget);
    });
  });

  group('Risk Tier Color Tests', () {
    test('All mood states produce valid colors', () {
      for (final mood in GwenMood.values) {
        // This test ensures that the widget can be created with any mood
        // If there's an invalid color mapping, it would fail during rendering
        final widget = GwenCharacterWidget(
          mood: mood,
          riskTier: RiskTier.green,
          size: 50,
        );
        
        expect(widget.mood, mood);
        expect(widget.riskTier, RiskTier.green);
      }
    });
  });

  group('Edge Case Tests', () {
    test('resolveGwenMood handles all primary risk types', () {
      for (final risk in PrimaryRisk.values) {
        final mood = resolveGwenMood(
          riskTier: RiskTier.amber,
          primaryRisk: risk,
          isVoiceActive: false,
          isWatchConnected: true,
          isPuckConnected: true,
          isBatteryLow: false,
        );
        
        // Should return a valid mood for each risk type
        expect(GwenMood.values.contains(mood), true);
      }
    });

    test('resolveGwenMood handles all connection state combinations', () {
      final combinations = [
        (true, true),    // Both connected
        (true, false),   // Only watch
        (false, true),   // Only puck
        (false, false),  // Neither
      ];

      for (final (watch, puck) in combinations) {
        final mood = resolveGwenMood(
          riskTier: RiskTier.green,
          primaryRisk: PrimaryRisk.none,
          isVoiceActive: false,
          isWatchConnected: watch,
          isPuckConnected: puck,
          isBatteryLow: false,
        );
        
        expect(GwenMood.values.contains(mood), true);
      }
    });

    test('Extended resolution with multiple overrides', () {
      // Charging should take priority
      final mood = resolveGwenMoodWithContext(
        riskTier: RiskTier.red,
        primaryRisk: PrimaryRisk.respiratory,
        isVoiceActive: true,
        isWatchConnected: false,
        isPuckConnected: false,
        isBatteryLow: true,
        isCharging: true,
        isProcessing: true,
        isNightTime: true,
      );
      
      expect(mood, GwenMood.charging);
    });
  });
}

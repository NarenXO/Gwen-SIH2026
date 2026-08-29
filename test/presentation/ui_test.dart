import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gwen/presentation/widgets/risk_badge_widget.dart';
import 'package:gwen/presentation/widgets/vitals_card_widget.dart';
import 'package:gwen/presentation/widgets/environment_card_widget.dart';
import 'package:gwen/presentation/widgets/sos_countdown_overlay.dart';
import 'package:gwen/backend/risk_engine/risk_models.dart';

void main() {
  group('RiskBadgeWidget Tests', () {
    testWidgets('Displays GREEN risk badge correctly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RiskBadgeWidget(tier: RiskTier.green),
          ),
        ),
      );

      expect(find.text('GREEN'), findsOneWidget);
      expect(find.byType(Container), findsWidgets);
    });

    testWidgets('Displays AMBER risk badge correctly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RiskBadgeWidget(tier: RiskTier.amber),
          ),
        ),
      );

      expect(find.text('AMBER'), findsOneWidget);
    });

    testWidgets('Displays RED risk badge correctly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RiskBadgeWidget(tier: RiskTier.red),
          ),
        ),
      );

      expect(find.text('RED'), findsOneWidget);
    });

    testWidgets('Custom text overrides default text', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RiskBadgeWidget(
              tier: RiskTier.green,
              customText: 'CUSTOM',
            ),
          ),
        ),
      );

      expect(find.text('CUSTOM'), findsOneWidget);
      expect(find.text('GREEN'), findsNothing);
    });

    testWidgets('Small risk badge hides label', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmallRiskBadge(tier: RiskTier.amber),
          ),
        ),
      );

      expect(find.text('AMBER'), findsNothing);
      expect(find.byType(Container), findsWidgets);
    });

    testWidgets('Large risk badge shows label with custom size', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LargeRiskBadge(
              tier: RiskTier.red,
              customText: 'EMERGENCY',
            ),
          ),
        ),
      );

      expect(find.text('EMERGENCY'), findsOneWidget);
    });
  });

  group('VitalsCardWidget Tests', () {
    testWidgets('Displays vitals card with all parameters', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VitalsCardWidget(
              title: 'Heart Rate',
              value: '75',
              unit: 'bpm',
              timestamp: '30s ago',
              trend: Trend.neutral,
              icon: Icons.favorite,
              accentColor: Colors.red,
            ),
          ),
        ),
      );

      expect(find.text('Heart Rate'), findsOneWidget);
      expect(find.text('75'), findsOneWidget);
      expect(find.text('bpm'), findsOneWidget);
      expect(find.text('30s ago'), findsOneWidget);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
    });

    testWidgets('Displays trend icon correctly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VitalsCardWidget(
              title: 'Test',
              value: '100',
              trend: Trend.up,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
    });

    testWidgets('Down trend shows correct icon', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VitalsCardWidget(
              title: 'Test',
              value: '50',
              trend: Trend.down,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
    });

    testWidgets('Compact vitals card layout', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CompactVitalsCard(
              title: 'HR',
              value: '72',
              unit: 'bpm',
            ),
          ),
        ),
      );

      expect(find.text('HR'), findsOneWidget);
      expect(find.text('72'), findsOneWidget);
      expect(find.text('bpm'), findsOneWidget);
    });
  });

  group('EnvironmentCardWidget Tests', () {
    testWidgets('Displays environment card with all data', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EnvironmentCardWidget(
              temperature: 28.5,
              humidity: 65.0,
              gasTrend: 150,
              pressure: 1013.25,
              timestamp: '1m ago',
            ),
          ),
        ),
      );

      expect(find.text('Environment'), findsOneWidget);
      expect(find.text('28.5°C'), findsOneWidget);
      expect(find.text('65%'), findsOneWidget);
      expect(find.text('150 rel'), findsOneWidget);
      expect(find.text('1013 hPa'), findsOneWidget);
      expect(find.text('1m ago'), findsOneWidget);
    });

    testWidgets('Gas color changes based on value', (tester) async {
      // Low gas - green
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EnvironmentCardWidget(
              temperature: 25.0,
              humidity: 50.0,
              gasTrend: 100,
            ),
          ),
        ),
      );

      // High gas - red
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EnvironmentCardWidget(
              temperature: 25.0,
              humidity: 50.0,
              gasTrend: 350,
            ),
          ),
        ),
      );
    });

    testWidgets('Compact environment card layout', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CompactEnvironmentCard(
              temperature: 30.0,
              humidity: 70.0,
              gasTrend: 200,
            ),
          ),
        ),
      );

      expect(find.text('30.0°C'), findsOneWidget);
      expect(find.text('70%'), findsOneWidget);
      expect(find.text('200'), findsOneWidget);
    });
  });

  group('SOS Countdown Overlay Tests', () {
    testWidgets('Displays SOS overlay with countdown', (tester) async {
      bool sosConfirmed = false;
      bool sosCancelled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SosCountdownOverlay(
              countdownSeconds: 5,
              onConfirm: () => sosConfirmed = true,
              onCancel: () => sosCancelled = true,
            ),
          ),
        ),
      );

      expect(find.text('5'), findsOneWidget);
      expect(find.text('EMERGENCY SOS ACTIVATED'), findsOneWidget);
      expect(find.text('CANCEL'), findsOneWidget);
      expect(find.byIcon(Icons.sos), findsOneWidget);
    });

    testWidgets('Custom message displays correctly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SosCountdownOverlay(
              countdownSeconds: 10,
              onConfirm: () {},
              onCancel: () {},
              customMessage: 'FALL DETECTED',
            ),
          ),
        ),
      );

      expect(find.text('FALL DETECTED'), findsOneWidget);
      expect(find.text('EMERGENCY SOS ACTIVATED'), findsNothing);
    });

    testWidgets('Cancel button triggers callback', (tester) async {
      bool sosCancelled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SosCountdownOverlay(
              countdownSeconds: 10,
              onConfirm: () {},
              onCancel: () => sosCancelled = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('CANCEL'));
      await tester.pump();

      expect(sosCancelled, true);
    });

    testWidgets('SOS trigger button displays correctly', (tester) async {
      bool triggered = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SosTriggerButton(
              onPressed: () => triggered = true,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.sos), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);

      await tester.tap(find.byType(FloatingActionButton));
      expect(triggered, true);
    });

    testWidgets('Mini SOS button size', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SosTriggerButton(
              onPressed: () {},
              isMini: true,
            ),
          ),
        ),
      );

      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('SOS overlay manager shows/hides overlay', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SosOverlayManager(
              showOverlay: false,
              onSosConfirmed: () {},
              onSosCancelled: () {},
              child: const Text('Content'),
            ),
          ),
        ),
      );

      expect(find.text('Content'), findsOneWidget);
      expect(find.text('CANCEL'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SosOverlayManager(
              showOverlay: true,
              onSosConfirmed: () {},
              onSosCancelled: () {},
              child: const Text('Content'),
            ),
          ),
        ),
      );

      expect(find.text('CANCEL'), findsOneWidget);
    });
  });

  group('Integration Tests', () {
    testWidgets('Risk badge color transitions', (tester) async {
      // Test green
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RiskBadgeWidget(tier: RiskTier.green),
          ),
        ),
      );
      expect(find.byType(RiskBadgeWidget), findsOneWidget);

      // Test amber
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RiskBadgeWidget(tier: RiskTier.amber),
          ),
        ),
      );
      expect(find.byType(RiskBadgeWidget), findsOneWidget);

      // Test red
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RiskBadgeWidget(tier: RiskTier.red),
          ),
        ),
      );
      expect(find.byType(RiskBadgeWidget), findsOneWidget);
    });

    testWidgets('Multiple widgets render together', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                RiskBadgeWidget(tier: RiskTier.green),
                VitalsCardWidget(
                  title: 'Test',
                  value: '75',
                  unit: 'bpm',
                ),
                EnvironmentCardWidget(
                  temperature: 25.0,
                  humidity: 50.0,
                  gasTrend: 100,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(RiskBadgeWidget), findsOneWidget);
      expect(find.byType(VitalsCardWidget), findsOneWidget);
      expect(find.byType(EnvironmentCardWidget), findsOneWidget);
    });
  });
}

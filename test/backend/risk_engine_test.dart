import 'package:test/test.dart';
import 'package:gwen/backend/risk_engine/risk_models.dart';
import 'package:gwen/backend/risk_engine/baseline_tracker.dart';
import 'package:gwen/backend/risk_engine/risk_engine.dart';

void main() {
  group('Baseline Tracker Tests', () {
    test('Baseline status transitions from learning to personalized', () {
      final tracker = BaselineTracker(alpha: 0.1);
      
      // Day 1-3: Learning phase
      for (int day = 1; day <= 3; day++) {
        final frame = VitalsInputFrame(
          timestamp: DateTime.now(),
          heartRate: 70.0,
          spo2: 98.0,
          ambientTemp: 25.0,
          humidity: 50.0,
          gasTrendRaw: 100,
          activityLevel: 'STILL',
        );
        tracker.updateBaseline(frame, currentDayIndex: day);
        expect(tracker.status, BaselineStatus.learning);
      }

      // Day 4-6: Provisional phase
      for (int day = 4; day <= 6; day++) {
        final frame = VitalsInputFrame(
          timestamp: DateTime.now(),
          heartRate: 72.0,
          spo2: 97.5,
          ambientTemp: 26.0,
          humidity: 55.0,
          gasTrendRaw: 105,
          activityLevel: 'STILL',
        );
        tracker.updateBaseline(frame, currentDayIndex: day);
        expect(tracker.status, BaselineStatus.provisional);
      }

      // Day 7+: Personalized phase
      final frame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 71.0,
        spo2: 98.0,
        ambientTemp: 25.5,
        humidity: 52.0,
        gasTrendRaw: 102,
        activityLevel: 'STILL',
      );
      tracker.updateBaseline(frame, currentDayIndex: 7);
      expect(tracker.status, BaselineStatus.personalized);
    });

    test('Baseline updates only with valid readings', () {
      final tracker = BaselineTracker(alpha: 0.1);
      final initialHrBaseline = tracker.hrRestingBaseline;
      
      // Invalid HR reading (activity not STILL)
      final invalidFrame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 100.0,
        spo2: 98.0,
        ambientTemp: 25.0,
        humidity: 50.0,
        gasTrendRaw: 100,
        activityLevel: 'ACTIVE',
      );
      tracker.updateBaseline(invalidFrame);
      
      // HR baseline should not change for non-STILL activity
      expect(tracker.hrRestingBaseline, closeTo(initialHrBaseline, 0.01));
      
      // Valid resting HR reading
      final validFrame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 75.0,
        spo2: 98.0,
        ambientTemp: 25.0,
        humidity: 50.0,
        gasTrendRaw: 100,
        activityLevel: 'STILL',
      );
      tracker.updateBaseline(validFrame);
      
      // HR baseline should update with EMA
      expect(tracker.hrRestingBaseline, isNot(closeTo(initialHrBaseline, 0.01)));
    });
  });

  group('Safety Override Tests', () {
    test('Low SpO2 triggers RED respiratory override', () {
      final engine = TwoStageRiskEngine();
      
      final lowSpo2Frame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 80.0,
        spo2: 88.0, // Below 90%
        ambientTemp: 25.0,
        humidity: 50.0,
        gasTrendRaw: 100,
        activityLevel: 'STILL',
      );
      
      final result = engine.evaluate(lowSpo2Frame);
      
      expect(result.tier, RiskTier.red);
      expect(result.primaryRisk, PrimaryRisk.respiratory);
      expect(result.gwenMood, 'emergency');
      expect(result.anomalyScore, 1.0);
    });

    test('High resting HR triggers RED cardio override', () {
      final engine = TwoStageRiskEngine();
      
      final highHrFrame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 160.0, // Above 150 bpm
        spo2: 98.0,
        ambientTemp: 25.0,
        humidity: 50.0,
        gasTrendRaw: 100,
        activityLevel: 'STILL', // Resting
      );
      
      final result = engine.evaluate(highHrFrame);
      
      expect(result.tier, RiskTier.red);
      expect(result.primaryRisk, PrimaryRisk.cardio);
      expect(result.gwenMood, 'emergency');
      expect(result.anomalyScore, 0.95);
    });

    test('Extreme heat with elevated HR triggers AMBER heat stress override', () {
      final engine = TwoStageRiskEngine();
      
      final heatFrame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 100.0, // Baseline (72) + 28 > 25
        spo2: 98.0,
        ambientTemp: 43.0, // Above 42°C
        humidity: 50.0,
        gasTrendRaw: 100,
        activityLevel: 'STILL',
      );
      
      final result = engine.evaluate(heatFrame);
      
      expect(result.tier, RiskTier.amber);
      expect(result.primaryRisk, PrimaryRisk.heatStress);
      expect(result.gwenMood, 'worried');
      expect(result.anomalyScore, 0.8);
    });
  });

  group('Risk Engine Classification Tests', () {
    test('Normal vitals return GREEN tier', () {
      final engine = TwoStageRiskEngine();
      
      final normalFrame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 75.0,
        spo2: 98.0,
        ambientTemp: 25.0,
        humidity: 50.0,
        gasTrendRaw: 100,
        activityLevel: 'STILL',
      );
      
      final result = engine.evaluate(normalFrame);
      
      expect(result.tier, RiskTier.green);
      expect(result.primaryRisk, PrimaryRisk.none);
      expect(result.gwenMood, 'calm');
      expect(result.anomalyScore, lessThanOrEqualTo(0.45));
    });

    test('High temperature and humidity classify as heat stress', () {
      final engine = TwoStageRiskEngine();
      
      final heatStressFrame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 90.0,
        spo2: 97.0,
        ambientTemp: 38.0, // Above 36°C
        humidity: 75.0, // Above 70%
        gasTrendRaw: 100,
        activityLevel: 'LIGHT',
      );
      
      final result = engine.evaluate(heatStressFrame);
      
      expect(result.primaryRisk, PrimaryRisk.heatStress);
      expect(result.tier, RiskTier.amber);
      expect(result.gwenMood, 'worried');
    });

    test('SpO2 drop classifies as respiratory risk', () {
      final engine = TwoStageRiskEngine();
      
      final respiratoryFrame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 85.0,
        spo2: 93.0, // 5% drop from baseline (98)
        ambientTemp: 25.0,
        humidity: 50.0,
        gasTrendRaw: 100,
        activityLevel: 'STILL',
      );
      
      final result = engine.evaluate(respiratoryFrame);
      
      expect(result.primaryRisk, PrimaryRisk.respiratory);
      expect(result.tier, RiskTier.amber);
    });

    test('Elevated gas trend classifies as respiratory risk', () {
      final engine = TwoStageRiskEngine();
      
      final gasFrame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 80.0,
        spo2: 97.0,
        ambientTemp: 25.0,
        humidity: 50.0,
        gasTrendRaw: 350, // Above 300
        activityLevel: 'STILL',
      );
      
      final result = engine.evaluate(gasFrame);
      
      expect(result.primaryRisk, PrimaryRisk.respiratory);
      expect(result.tier, RiskTier.amber);
    });

    test('Cardio strain classification', () {
      final engine = TwoStageRiskEngine();
      
      final cardioFrame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 110.0, // Baseline (72) + 38 > 35
        spo2: 98.0,
        ambientTemp: 25.0,
        humidity: 50.0,
        gasTrendRaw: 100,
        activityLevel: 'LIGHT', // Not INTENSE
      );
      
      final result = engine.evaluate(cardioFrame);
      
      expect(result.primaryRisk, PrimaryRisk.cardio);
      expect(result.tier, RiskTier.amber);
    });

    test('Fatigue classification for intense activity', () {
      final engine = TwoStageRiskEngine();
      
      final fatigueFrame = VitalsInputFrame(
        timestamp: DateTime.now(),
        heartRate: 120.0, // High HR delta
        spo2: 98.0,
        ambientTemp: 25.0,
        humidity: 50.0,
        gasTrendRaw: 100,
        activityLevel: 'INTENSE',
      );
      
      final result = engine.evaluate(fatigueFrame);
      
      expect(result.primaryRisk, PrimaryRisk.fatigue);
      expect(result.tier, RiskTier.amber);
    });
  });

  group('JSON Serialization Tests', () {
    test('RiskAssessmentOutput serializes with correct format', () {
      final output = RiskAssessmentOutput(
        tier: RiskTier.amber,
        primaryRisk: PrimaryRisk.heatStress,
        gwenMood: 'worried',
        guidanceText: 'Test guidance',
        isDiagnostic: false,
        anomalyScore: 0.75,
        baselineStatus: BaselineStatus.provisional,
      );
      
      final json = output.toJson();
      
      expect(json['tier'], 'AMBER');
      expect(json['primary_risk'], 'Heat Stress');
      expect(json['gwen_mood'], 'worried');
      expect(json['guidance_text'], 'Test guidance');
      expect(json['is_diagnostic'], false);
      expect(json['anomaly_score'], 0.75);
      expect(json['baseline_status'], 'provisional');
    });

    test('PrimaryRisk enum formats correctly', () {
      final risks = [
        PrimaryRisk.heatStress,
        PrimaryRisk.respiratory,
        PrimaryRisk.cardio,
        PrimaryRisk.fatigue,
        PrimaryRisk.none,
      ];
      
      final expectedNames = [
        'Heat Stress',
        'Respiratory Risk',
        'Cardio Strain',
        'Fatigue / Exhaustion',
        'None',
      ];
      
      for (int i = 0; i < risks.length; i++) {
        final output = RiskAssessmentOutput(
          tier: RiskTier.green,
          primaryRisk: risks[i],
          gwenMood: 'calm',
          guidanceText: 'Test',
          anomalyScore: 0.0,
          baselineStatus: BaselineStatus.learning,
        );
        
        expect(output.toJson()['primary_risk'], expectedNames[i]);
      }
    });

    test('RiskTier enum converts to uppercase', () {
      final tiers = [RiskTier.green, RiskTier.amber, RiskTier.red];
      final expected = ['GREEN', 'AMBER', 'RED'];
      
      for (int i = 0; i < tiers.length; i++) {
        final output = RiskAssessmentOutput(
          tier: tiers[i],
          primaryRisk: PrimaryRisk.none,
          gwenMood: 'calm',
          guidanceText: 'Test',
          anomalyScore: 0.0,
          baselineStatus: BaselineStatus.learning,
        );
        
        expect(output.toJson()['tier'], expected[i]);
      }
    });
  });

  group('EMA Calculation Tests', () {
    test('EMA smooths baseline values over time', () {
      final tracker = BaselineTracker(alpha: 0.1);
      final initialBaseline = tracker.hrRestingBaseline;
      
      // Add several readings
      for (int i = 0; i < 10; i++) {
        final frame = VitalsInputFrame(
          timestamp: DateTime.now(),
          heartRate: 80.0 + (i * 2), // Gradually increasing
          spo2: 98.0,
          ambientTemp: 25.0,
          humidity: 50.0,
          gasTrendRaw: 100,
          activityLevel: 'STILL',
        );
        tracker.updateBaseline(frame);
      }
      
      // Baseline should have moved towards new values but smoothed
      expect(tracker.hrRestingBaseline, greaterThan(initialBaseline));
      expect(tracker.hrRestingBaseline, lessThan(90.0)); // Should be smoothed, not just the last value
    });
  });
}

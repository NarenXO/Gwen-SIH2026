import 'dart:math';
import 'risk_models.dart';
import 'baseline_tracker.dart';

class TwoStageRiskEngine {
  final BaselineTracker baselineTracker;

  TwoStageRiskEngine({BaselineTracker? tracker})
      : baselineTracker = tracker ?? BaselineTracker();

  RiskAssessmentOutput evaluate(VitalsInputFrame input, {int currentDayIndex = 1}) {
    // Update baseline state machine
    baselineTracker.updateBaseline(input, currentDayIndex: currentDayIndex);

    // ----------------------------------------------------
    // STEP 1: Hard Safety Overrides (Rule-Based Safety Net)
    // ----------------------------------------------------
    if (input.spo2 < 90.0 && input.spo2 > 0) {
      return RiskAssessmentOutput(
        tier: RiskTier.red,
        primaryRisk: PrimaryRisk.respiratory,
        gwenMood: 'emergency',
        guidanceText: 'Oxygen levels are low. Sit upright and seek fresh air immediately.',
        anomalyScore: 1.0,
        baselineStatus: baselineTracker.status,
      );
    }

    if (input.heartRate > 150.0 && input.activityLevel == 'STILL') {
      return RiskAssessmentOutput(
        tier: RiskTier.red,
        primaryRisk: PrimaryRisk.cardio,
        gwenMood: 'emergency',
        guidanceText: 'High heart rate while resting. Stop physical activity and rest.',
        anomalyScore: 0.95,
        baselineStatus: baselineTracker.status,
      );
    }

    if (input.ambientTemp > 42.0 &&
        input.heartRate > (baselineTracker.hrRestingBaseline + 25)) {
      return RiskAssessmentOutput(
        tier: RiskTier.amber,
        primaryRisk: PrimaryRisk.heatStress,
        gwenMood: 'worried',
        guidanceText: 'Extreme heat exposure detected. Sip water and find shade.',
        anomalyScore: 0.8,
        baselineStatus: baselineTracker.status,
      );
    }

    // ----------------------------------------------------
    // STEP 2: Stage 1 - Statistical Anomaly Detection
    // ----------------------------------------------------
    final hrDelta = (input.heartRate - baselineTracker.hrRestingBaseline).abs();
    final spo2Delta = (baselineTracker.spo2Baseline - input.spo2).abs();
    
    // Z-score style anomaly calculation
    final hrAnomaly = hrDelta / 15.0; // Standard deviation proxy
    final spo2Anomaly = spo2Delta / 3.0;
    final tempAnomaly = max(0.0, input.ambientTemp - 35.0) / 5.0;

    final anomalyScore = min(1.0, sqrt((hrAnomaly * hrAnomaly) + (spo2Anomaly * spo2Anomaly) + (tempAnomaly * tempAnomaly)) / 2.0);
    final isUnusual = anomalyScore > 0.45;

    // If no anomaly detected, return GREEN
    if (!isUnusual) {
      return RiskAssessmentOutput(
        tier: RiskTier.green,
        primaryRisk: PrimaryRisk.none,
        gwenMood: 'calm',
        guidanceText: 'Vitals and environment are stable.',
        anomalyScore: anomalyScore,
        baselineStatus: baselineTracker.status,
      );
    }

    // ----------------------------------------------------
    // STEP 3: Stage 2 - Risk Category Classifier
    // ----------------------------------------------------
    PrimaryRisk detectedRisk = PrimaryRisk.none;
    RiskTier tier = RiskTier.amber;
    String mood = 'worried';
    String guidance = 'Stay aware of your surroundings and rest if needed.';

    // Heat Stress Classification
    if (input.ambientTemp > 36.0 || (input.ambientTemp > 32.0 && input.humidity > 70.0)) {
      detectedRisk = PrimaryRisk.heatStress;
      guidance = 'High heat and humidity load. Stay hydrated in cool areas.';
      if (anomalyScore > 0.75) {
        tier = RiskTier.red;
        mood = 'alert';
      }
    }
    // Respiratory Risk Classification
    else if (spo2Delta >= 4.0 || input.gasTrendRaw > 300) {
      detectedRisk = PrimaryRisk.respiratory;
      guidance = 'Air quality change or slight SpO2 drop. Take slow, deep breaths.';
      if (spo2Delta >= 6.0) {
        tier = RiskTier.red;
        mood = 'emergency';
      }
    }
    // Cardio Strain Classification
    else if (input.heartRate > (baselineTracker.hrRestingBaseline + 35) && input.activityLevel != 'INTENSE') {
      detectedRisk = PrimaryRisk.cardio;
      guidance = 'Heart rate is elevated above baseline. Take a moment to rest.';
    }
    // Fatigue / Exhaustion Classification
    else if (input.activityLevel == 'INTENSE' && hrDelta > 40) {
      detectedRisk = PrimaryRisk.fatigue;
      guidance = 'High physical exertion recorded. Take a rest and drink water.';
    }

    return RiskAssessmentOutput(
      tier: tier,
      primaryRisk: detectedRisk,
      gwenMood: mood,
      guidanceText: guidance,
      anomalyScore: anomalyScore,
      baselineStatus: baselineTracker.status,
    );
  }
}

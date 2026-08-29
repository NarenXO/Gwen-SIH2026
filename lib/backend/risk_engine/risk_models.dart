import 'dart:convert';

enum RiskTier { green, amber, red }
enum PrimaryRisk { none, heatStress, respiratory, cardio, fatigue }
enum BaselineStatus { learning, provisional, personalized }

class VitalsInputFrame {
  final DateTime timestamp;
  final double heartRate;
  final double spo2;
  final double ambientTemp;
  final double humidity;
  final int gasTrendRaw;
  final String activityLevel; // "STILL", "LIGHT", "ACTIVE", "INTENSE"

  VitalsInputFrame({
    required this.timestamp,
    required this.heartRate,
    required this.spo2,
    required this.ambientTemp,
    required this.humidity,
    required this.gasTrendRaw,
    required this.activityLevel,
  });
}

class RiskAssessmentOutput {
  final RiskTier tier;
  final PrimaryRisk primaryRisk;
  final String gwenMood;
  final String guidanceText;
  final bool isDiagnostic;
  final double anomalyScore;
  final BaselineStatus baselineStatus;

  RiskAssessmentOutput({
    required this.tier,
    required this.primaryRisk,
    required this.gwenMood,
    required this.guidanceText,
    this.isDiagnostic = false,
    required this.anomalyScore,
    required this.baselineStatus,
  });

  Map<String, dynamic> toJson() => {
        'tier': tier.name.toUpperCase(),
        'primary_risk': _formatPrimaryRisk(primaryRisk),
        'gwen_mood': gwenMood,
        'guidance_text': guidanceText,
        'is_diagnostic': isDiagnostic,
        'anomaly_score': double.parse(anomalyScore.toStringAsFixed(3)),
        'baseline_status': baselineStatus.name,
      };

  static String _formatPrimaryRisk(PrimaryRisk risk) {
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
      default:
        return 'None';
    }
  }

  @override
  String toString() => jsonEncode(toJson());
}

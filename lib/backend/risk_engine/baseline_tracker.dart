import 'dart:math';
import 'risk_models.dart';

class BaselineTracker {
  final double alpha; // Smoothing factor for Exponential Moving Average (EMA)
  
  double _hrRestingBaseline = 72.0;
  double _spo2Baseline = 98.0;
  double _tempBaseline = 28.0;
  int _sampleCount = 0;
  int _daysTracked = 1;

  BaselineTracker({this.alpha = 0.1});

  double get hrRestingBaseline => _hrRestingBaseline;
  double get spo2Baseline => _spo2Baseline;
  double get tempBaseline => _tempBaseline;

  BaselineStatus get status {
    if (_daysTracked <= 3) return BaselineStatus.learning;
    if (_daysTracked <= 6) return BaselineStatus.provisional;
    return BaselineStatus.personalized;
  }

  void updateBaseline(VitalsInputFrame frame, {int currentDayIndex = 1}) {
    _daysTracked = max(_daysTracked, currentDayIndex);
    _sampleCount++;

    // Update HR baseline only when resting and within valid range
    if (frame.activityLevel == "STILL" && frame.heartRate > 40 && frame.heartRate < 120) {
      _hrRestingBaseline = (alpha * frame.heartRate) + ((1 - alpha) * _hrRestingBaseline);
    }

    // Update SpO2 baseline when within valid range
    if (frame.spo2 >= 85 && frame.spo2 <= 100) {
      _spo2Baseline = (alpha * frame.spo2) + ((1 - alpha) * _spo2Baseline);
    }

    // Update temperature baseline when within valid range
    if (frame.ambientTemp > 0 && frame.ambientTemp < 55) {
      _tempBaseline = (alpha * frame.ambientTemp) + ((1 - alpha) * _tempBaseline);
    }
  }
}

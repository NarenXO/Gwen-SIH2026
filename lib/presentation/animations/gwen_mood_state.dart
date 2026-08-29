import '../../backend/risk_engine/risk_models.dart';

/// 20 distinct mood states for the GWEN character
enum GwenMood {
  // Baseline moods
  calm,
  happy,
  focused,
  sleepy,
  resting,

  // Risk & Alerts
  curious,
  worried,
  alert,
  emergency,
  recovering,

  // Interaction
  listening,
  thinking,
  speaking,
  nudging,
  hydrating,

  // System & Hardware
  charging,
  offlineMesh,
  searchingWatch,
  lowBattery,
  error,
}

/// Mood resolution function that maps system state to character mood
GwenMood resolveGwenMood({
  required RiskTier riskTier,
  required PrimaryRisk primaryRisk,
  required bool isVoiceActive,
  required bool isWatchConnected,
  required bool isPuckConnected,
  required bool isBatteryLow,
}) {
  // Priority 1: Emergency states
  if (riskTier == RiskTier.red) {
    if (primaryRisk == PrimaryRisk.respiratory || primaryRisk == PrimaryRisk.cardio) {
      return GwenMood.emergency;
    }
    return GwenMood.alert;
  }

  // Priority 2: Voice interaction states
  if (isVoiceActive) {
    return GwenMood.listening;
  }

  // Priority 3: Hardware/system states
  if (isBatteryLow) {
    return GwenMood.lowBattery;
  }

  if (!isWatchConnected && !isPuckConnected) {
    return GwenMood.searchingWatch;
  }

  if (!isPuckConnected) {
    return GwenMood.offlineMesh;
  }

  // Priority 4: Warning states
  if (riskTier == RiskTier.amber) {
    switch (primaryRisk) {
      case PrimaryRisk.heatStress:
        return GwenMood.hydrating;
      case PrimaryRisk.respiratory:
        return GwenMood.worried;
      case PrimaryRisk.cardio:
        return GwenMood.alert;
      case PrimaryRisk.fatigue:
        return GwenMood.resting;
      case PrimaryRisk.none:
        return GwenMood.curious;
    }
  }

  // Priority 5: Baseline states
  if (riskTier == RiskTier.green) {
    // Determine based on time/activity (could be extended with time of day)
    return GwenMood.calm;
  }

  // Default fallback
  return GwenMood.calm;
}

/// Extended mood resolution with additional context
GwenMood resolveGwenMoodWithContext({
  required RiskTier riskTier,
  required PrimaryRisk primaryRisk,
  required bool isVoiceActive,
  required bool isWatchConnected,
  required bool isPuckConnected,
  required bool isBatteryLow,
  bool isCharging = false,
  bool isNightTime = false,
  bool isProcessing = false,
}) {
  // Override for charging state
  if (isCharging) {
    return GwenMood.charging;
  }

  // Override for processing state
  if (isProcessing) {
    return GwenMood.thinking;
  }

  // Night time baseline adjustment
  if (isNightTime && riskTier == RiskTier.green) {
    return GwenMood.sleepy;
  }

  // Use standard resolution
  return resolveGwenMood(
    riskTier: riskTier,
    primaryRisk: primaryRisk,
    isVoiceActive: isVoiceActive,
    isWatchConnected: isWatchConnected,
    isPuckConnected: isPuckConnected,
    isBatteryLow: isBatteryLow,
  );
}

/// Get display name for mood
String getMoodDisplayName(GwenMood mood) {
  switch (mood) {
    case GwenMood.calm:
      return 'Calm';
    case GwenMood.happy:
      return 'Happy';
    case GwenMood.focused:
      return 'Focused';
    case GwenMood.sleepy:
      return 'Sleepy';
    case GwenMood.resting:
      return 'Resting';
    case GwenMood.curious:
      return 'Curious';
    case GwenMood.worried:
      return 'Worried';
    case GwenMood.alert:
      return 'Alert';
    case GwenMood.emergency:
      return 'Emergency';
    case GwenMood.recovering:
      return 'Recovering';
    case GwenMood.listening:
      return 'Listening';
    case GwenMood.thinking:
      return 'Thinking';
    case GwenMood.speaking:
      return 'Speaking';
    case GwenMood.nudging:
      return 'Nudging';
    case GwenMood.hydrating:
      return 'Hydrating';
    case GwenMood.charging:
      return 'Charging';
    case GwenMood.offlineMesh:
      return 'Offline Mesh';
    case GwenMood.searchingWatch:
      return 'Searching Watch';
    case GwenMood.lowBattery:
      return 'Low Battery';
    case GwenMood.error:
      return 'Error';
  }
}

/// Get mood category for grouping
String getMoodCategory(GwenMood mood) {
  switch (mood) {
    case GwenMood.calm:
    case GwenMood.happy:
    case GwenMood.focused:
    case GwenMood.sleepy:
    case GwenMood.resting:
      return 'Baseline';
    case GwenMood.curious:
    case GwenMood.worried:
    case GwenMood.alert:
    case GwenMood.emergency:
    case GwenMood.recovering:
      return 'Risk & Alerts';
    case GwenMood.listening:
    case GwenMood.thinking:
    case GwenMood.speaking:
    case GwenMood.nudging:
    case GwenMood.hydrating:
      return 'Interaction';
    case GwenMood.charging:
    case GwenMood.offlineMesh:
    case GwenMood.searchingWatch:
    case GwenMood.lowBattery:
    case GwenMood.error:
      return 'System & Hardware';
  }
}

/// Get all moods in a category
List<GwenMood> getMoodsByCategory(String category) {
  return GwenMood.values.where((mood) => getMoodCategory(mood) == category).toList();
}

/// Check if mood is a baseline state
bool isBaselineMood(GwenMood mood) {
  return getMoodCategory(mood) == 'Baseline';
}

/// Check if mood is an alert state
bool isAlertMood(GwenMood mood) {
  return getMoodCategory(mood) == 'Risk & Alerts';
}

/// Check if mood is a system state
bool isSystemMood(GwenMood mood) {
  return getMoodCategory(mood) == 'System & Hardware';
}

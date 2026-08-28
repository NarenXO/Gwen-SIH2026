// Owner: Team Contract (agreed by all members)
// Part of GWEN — SIH 2026
// ──────────────────────────────────────────────
// SHARED CONTRACT — DO NOT MODIFY WITHOUT TEAM CONSENSUS
// This file defines the exact data format shared between all team members
// ──────────────────────────────────────────────

class WatchReading {
  final int heartRate;        // BPM — use -1 if unavailable
  final double spO2;          // % — use -1.0 if unavailable
  final String activityLevel; // "rest" | "light" | "moderate" | "intense"
  final double sleepScore;    // 0–100 — use -1.0 if no data yet
  final DateTime timestamp;

  const WatchReading({
    required this.heartRate,
    required this.spO2,
    required this.activityLevel,
    required this.sleepScore,
    required this.timestamp,
  });
}

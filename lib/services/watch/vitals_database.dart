import 'dart:async';
import 'normalized_vitals_frame.dart';

enum BaselineStatus { learning, provisional, personalized }

class VitalMetric {
  final int? id;
  final DateTime timestamp;
  final double? heartRate;
  final double? spo2;
  final int? stepCountDelta;
  final bool isSyncedToRiskEngine;

  VitalMetric({
    this.id,
    required this.timestamp,
    this.heartRate,
    this.spo2,
    this.stepCountDelta,
    this.isSyncedToRiskEngine = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'heart_rate': heartRate,
      'spo2': spo2,
      'step_count_delta': stepCountDelta,
      'is_synced_to_risk_engine': isSyncedToRiskEngine ? 1 : 0,
    };
  }

  factory VitalMetric.fromMap(Map<String, dynamic> map) {
    return VitalMetric(
      id: map['id'] as int?,
      timestamp: DateTime.parse(map['timestamp'] as String),
      heartRate: (map['heart_rate'] as num?)?.toDouble(),
      spo2: (map['spo2'] as num?)?.toDouble(),
      stepCountDelta: map['step_count_delta'] as int?,
      isSyncedToRiskEngine: (map['is_synced_to_risk_engine'] as int?) == 1,
    );
  }
}

class BaselineStore {
  final int? id;
  final String metricName;
  final double emaValue;
  final int sampleCount;
  final DateTime lastUpdated;
  final BaselineStatus baselineStatus;

  BaselineStore({
    this.id,
    required this.metricName,
    required this.emaValue,
    required this.sampleCount,
    required this.lastUpdated,
    required this.baselineStatus,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'metric_name': metricName,
      'ema_value': emaValue,
      'sample_count': sampleCount,
      'last_updated': lastUpdated.toIso8601String(),
      'baseline_status': baselineStatus.name,
    };
  }

  factory BaselineStore.fromMap(Map<String, dynamic> map) {
    return BaselineStore(
      id: map['id'] as int?,
      metricName: map['metric_name'] as String,
      emaValue: (map['ema_value'] as num).toDouble(),
      sampleCount: map['sample_count'] as int,
      lastUpdated: DateTime.parse(map['last_updated'] as String),
      baselineStatus: _parseBaselineStatus(map['baseline_status'] as String),
    );
  }

  static BaselineStatus _parseBaselineStatus(String status) {
    switch (status.toLowerCase()) {
      case 'learning':
        return BaselineStatus.learning;
      case 'provisional':
        return BaselineStatus.provisional;
      case 'personalized':
        return BaselineStatus.personalized;
      default:
        return BaselineStatus.learning;
    }
  }
}

class VitalsDatabase {
  // Database schema version and name
  static const String databaseName = 'gwen_vitals.db';
  static const int databaseVersion = 1;

  // Table names
  static const String vitalMetricsTable = 'vital_metrics';
  static const String baselineStoreTable = 'baseline_store';

  // Create table SQL statements
  static const String createVitalMetricsTable = '''
    CREATE TABLE $vitalMetricsTable (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      timestamp TEXT NOT NULL,
      heart_rate REAL,
      spo2 REAL,
      step_count_delta INTEGER,
      is_synced_to_risk_engine INTEGER DEFAULT 0
    )
  ''';

  static const String createBaselineStoreTable = '''
    CREATE TABLE $baselineStoreTable (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      metric_name TEXT NOT NULL UNIQUE,
      ema_value REAL NOT NULL,
      sample_count INTEGER NOT NULL,
      last_updated TEXT NOT NULL,
      baseline_status TEXT NOT NULL
    )
  ''';

  // Index creation
  static const String createTimestampIndex = '''
    CREATE INDEX idx_timestamp ON $vitalMetricsTable(timestamp)
  ''';

  static const String createSyncStatusIndex = '''
    CREATE INDEX idx_sync_status ON $vitalMetricsTable(is_synced_to_risk_engine)
  ''';

  // Mock database storage (in-memory for this implementation)
  final List<VitalMetric> _vitalMetrics = [];
  final List<BaselineStore> _baselineStore = [];
  int _nextId = 1;

  /// Initialize the database
  Future<void> initialize() async {
    // In a real implementation, this would open the SQLite database
    // For now, we'll use in-memory storage
    await Future.delayed(const Duration(milliseconds: 50));
  }

  /// Insert a vital metric record
  Future<int> insertVitalMetric(VitalMetric metric) async {
    final newMetric = VitalMetric(
      id: _nextId++,
      timestamp: metric.timestamp,
      heartRate: metric.heartRate,
      spo2: metric.spo2,
      stepCountDelta: metric.stepCountDelta,
      isSyncedToRiskEngine: metric.isSyncedToRiskEngine,
    );
    _vitalMetrics.add(newMetric);
    return newMetric.id!;
  }

  /// Insert multiple vital metrics in batch
  Future<void> insertVitalMetricsBatch(List<VitalMetric> metrics) async {
    for (final metric in metrics) {
      await insertVitalMetric(metric);
    }
  }

  /// Get vital metrics within a time range
  Future<List<VitalMetric>> getVitalMetricsInRange(
    DateTime start,
    DateTime end,
  ) async {
    return _vitalMetrics
        .where((m) =>
            m.timestamp.isAfter(start) && m.timestamp.isBefore(end))
        .toList();
  }

  /// Get the latest vital metric reading
  Future<VitalMetric?> getLatestVitalMetric() async {
    if (_vitalMetrics.isEmpty) return null;
    return _vitalMetrics.reduce((a, b) =>
        a.timestamp.isAfter(b.timestamp) ? a : b);
  }

  /// Get unsynced vital metrics for risk engine processing
  Future<List<VitalMetric>> getUnsyncedVitalMetrics() async {
    return _vitalMetrics
        .where((m) => !m.isSyncedToRiskEngine)
        .toList();
  }

  /// Mark vital metrics as synced to risk engine
  Future<void> markAsSynced(List<int> ids) async {
    for (final metric in _vitalMetrics) {
      if (ids.contains(metric.id)) {
        final index = _vitalMetrics.indexOf(metric);
        _vitalMetrics[index] = VitalMetric(
          id: metric.id,
          timestamp: metric.timestamp,
          heartRate: metric.heartRate,
          spo2: metric.spo2,
          stepCountDelta: metric.stepCountDelta,
          isSyncedToRiskEngine: true,
        );
      }
    }
  }

  /// Get or create baseline store entry
  Future<BaselineStore?> getBaselineStore(String metricName) async {
    try {
      return _baselineStore.firstWhere((b) => b.metricName == metricName);
    } catch (e) {
      return null;
    }
  }

  /// Update or insert baseline store entry
  Future<void> upsertBaselineStore(BaselineStore baseline) async {
    final existingIndex = _baselineStore.indexWhere(
      (b) => b.metricName == baseline.metricName,
    );

    if (existingIndex >= 0) {
      _baselineStore[existingIndex] = BaselineStore(
        id: _baselineStore[existingIndex].id,
        metricName: baseline.metricName,
        emaValue: baseline.emaValue,
        sampleCount: baseline.sampleCount,
        lastUpdated: baseline.lastUpdated,
        baselineStatus: baseline.baselineStatus,
      );
    } else {
      _baselineStore.add(BaselineStore(
        id: _nextId++,
        metricName: baseline.metricName,
        emaValue: baseline.emaValue,
        sampleCount: baseline.sampleCount,
        lastUpdated: baseline.lastUpdated,
        baselineStatus: baseline.baselineStatus,
      ));
    }
  }

  /// Get all baseline stores
  Future<List<BaselineStore>> getAllBaselineStores() async {
    return List.from(_baselineStore);
  }

  /// Delete old vital metrics (cleanup)
  Future<void> deleteOldMetrics(DateTime cutoffDate) async {
    _vitalMetrics.removeWhere((m) => m.timestamp.isBefore(cutoffDate));
  }

  /// Get database statistics
  Future<Map<String, int>> getDatabaseStats() async {
    return {
      'total_vital_metrics': _vitalMetrics.length,
      'unsynced_metrics': _vitalMetrics.where((m) => !m.isSyncedToRiskEngine).length,
      'baseline_entries': _baselineStore.length,
    };
  }

  /// Clear all data (for testing purposes)
  Future<void> clearAllData() async {
    _vitalMetrics.clear();
    _baselineStore.clear();
    _nextId = 1;
  }

  /// Close database connection
  Future<void> close() async {
    // In a real implementation, this would close the SQLite connection
    await Future.delayed(const Duration(milliseconds: 10));
  }
}

/// Privacy guardrails for voice assistant
/// Ensures no raw personal health data is transmitted to cloud services
class VoiceGuardrails {
  /// List of forbidden keys that should never be sent to cloud services
  static const Set<String> _forbiddenKeys = {
    // Heart rate data
    'heartRate',
    'heart_rate',
    'hr',
    'bpm',
    'pulse',
    
    // Oxygen saturation
    'spo2',
    'oxygen_saturation',
    'o2',
    
    // GPS/Location data
    'gps',
    'latitude',
    'longitude',
    'location',
    'coordinates',
    'lat',
    'lon',
    
    // Other raw vitals
    'temperature',
    'temp',
    'humidity',
    'gas_trend',
    'gasTrend',
    'respiratory_rate',
    'rr',
    'blood_pressure',
    'bp',
    'systolic',
    'diastolic',
    
    // Identifiers
    'user_id',
    'userId',
    'device_id',
    'deviceId',
    'serial',
    'imei',
    
    // Raw data markers
    'raw',
    'raw_data',
    'unprocessed',
    'vitals',
    'biometric',
  };

  /// List of diagnostic terms that should be avoided in responses
  static const Set<String> _diagnosticTerms = {
    'disease',
    'diagnosis',
    'diagnose',
    'condition',
    'disorder',
    'syndrome',
    'illness',
    'sickness',
    'ailment',
    'medical condition',
    'you have',
    'you suffer from',
    'you are suffering',
    'patient',
  };

  /// Assert that payload contains no raw vitals or forbidden data
  /// Throws PrivacyViolationException if forbidden data is detected
  static void assertNoRawVitals(Map<String, dynamic> payload) {
    final violations = _detectViolations(payload);
    
    if (violations.isNotEmpty) {
      throw PrivacyViolationException(
        'Payload contains forbidden data: ${violations.join(", ")}',
        violations: violations,
      );
    }
  }

  /// Detect privacy violations in payload
  static List<String> _detectViolations(Map<String, dynamic> payload, {String prefix = ''}) {
    final violations = <String>[];

    for (final entry in payload.entries) {
      final key = entry.key.toLowerCase();
      final value = entry.value;
      final fullKey = prefix.isEmpty ? key : '$prefix.$key';

      // Check if key is forbidden
      if (_isForbiddenKey(key)) {
        violations.add(fullKey);
        continue;
      }

      // Recursively check nested objects
      if (value is Map<String, dynamic>) {
        violations.addAll(_detectViolations(value, prefix: fullKey));
      } else if (value is List) {
        for (int i = 0; i < value.length; i++) {
          if (value[i] is Map<String, dynamic>) {
            violations.addAll(_detectViolations(value[i], prefix: '$fullKey[$i]'));
          }
        }
      }
    }

    return violations;
  }

  /// Check if a key is forbidden
  static bool _isForbiddenKey(String key) {
    return _forbiddenKeys.contains(key) || key.contains('raw');
  }

  /// Sanitize payload by removing forbidden keys
  /// Returns a new map with only safe data
  static Map<String, dynamic> sanitizePayload(Map<String, dynamic> payload) {
    final sanitized = <String, dynamic>{};

    for (final entry in payload.entries) {
      final key = entry.key;
      final value = entry.value;

      // Skip forbidden keys
      if (_isForbiddenKey(key.toLowerCase())) {
        continue;
      }

      // Recursively sanitize nested objects
      if (value is Map<String, dynamic>) {
        sanitized[key] = sanitizePayload(value);
      } else if (value is List) {
        final sanitizedList = <dynamic>[];
        for (final item in value) {
          if (item is Map<String, dynamic>) {
            sanitizedList.add(sanitizePayload(item));
          } else {
            sanitizedList.add(item);
          }
        }
        sanitized[key] = sanitizedList;
      } else {
        sanitized[key] = value;
      }
    }

    return sanitized;
  }

  /// Check if response text contains diagnostic language
  /// Returns true if diagnostic terms are found
  static bool containsDiagnosticLanguage(String text) {
    final lowerText = text.toLowerCase();
    for (final term in _diagnosticTerms) {
      if (lowerText.contains(term)) {
        return true;
      }
    }
    return false;
  }

  /// Filter diagnostic language from response text
  /// Replaces diagnostic terms with safer alternatives
  static String filterDiagnosticLanguage(String text) {
    String filtered = text;
    
    // Replace diagnostic terms with safer alternatives
    final replacements = {
      'you have': 'your readings show',
      'you suffer from': 'you may be experiencing',
      'diagnosis': 'assessment',
      'disease': 'health concern',
      'condition': 'pattern',
      'disorder': 'variation',
    };

    for (final entry in replacements.entries) {
      filtered = filtered.replaceAll(
        RegExp(entry.key, caseSensitive: false),
        entry.value,
      );
    }

    return filtered;
  }

  /// Validate response text is appropriate and non-diagnostic
  /// Throws ResponseValidationException if inappropriate language is found
  static void validateResponseText(String text) {
    if (containsDiagnosticLanguage(text)) {
      throw ResponseValidationException(
        'Response contains diagnostic language',
        originalText: text,
      );
    }

    // Check for other inappropriate patterns
    if (_containsInappropriatePatterns(text)) {
      throw ResponseValidationException(
        'Response contains inappropriate patterns',
        originalText: text,
      );
    }
  }

  /// Check for inappropriate patterns in response
  static bool _containsInappropriatePatterns(String text) {
    final lowerText = text.toLowerCase();
    
    // Check for overly authoritative medical statements
    final authoritarianPatterns = [
      'you must',
      'you need to',
      'required to',
      'mandatory',
    ];

    for (final pattern in authoritarianPatterns) {
      if (lowerText.contains(pattern)) {
        return true;
      }
    }

    return false;
  }

  /// Check if a RiskSummaryForLlm is safe for transmission
  static bool isRiskSummarySafe(RiskSummaryForLlm summary) {
    try {
      assertNoRawVitals(summary.toJson());
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get list of forbidden keys for debugging/logging
  static Set<String> get forbiddenKeys => Set.unmodifiable(_forbiddenKeys);

  /// Get list of diagnostic terms for debugging/logging
  static Set<String> get diagnosticTerms => Set.unmodifiable(_diagnosticTerms);
}

/// Exception thrown when privacy violation is detected
class PrivacyViolationException implements Exception {
  final String message;
  final List<String> violations;

  PrivacyViolationException(this.message, {required this.violations});

  @override
  String toString() => 'PrivacyViolationException: $message (Violations: ${violations.join(", ")})';
}

/// Exception thrown when response validation fails
class ResponseValidationException implements Exception {
  final String message;
  final String originalText;

  ResponseValidationException(this.message, {required this.originalText});

  @override
  String toString() => 'ResponseValidationException: $message (Original: "$originalText")';
}

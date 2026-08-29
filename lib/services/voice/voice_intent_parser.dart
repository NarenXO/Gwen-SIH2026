import 'voice_models.dart';

/// Lightweight on-device intent parser using keyword/regex rules
class VoiceIntentParser {
  /// Locale-specific keyword patterns
  static const Map<String, Map<VoiceIntent, List<String>>> _localePatterns = {
    'en': {
      VoiceIntent.checkStatus: [
        r'how am i',
        r'what(?:\'|’)?s my status',
        r'current status',
        r'my health',
        r'how(?:\'|’)?s my health',
        r'check status',
        r'health check',
        r'am i ok',
        r'am i okay',
        r'tell me my status',
      ],
      VoiceIntent.explainRisk: [
        r'why (?:amber|red|green)',
        r'explain (?:the )?risk',
        r'what(?:\'|’)?s the risk',
        r'risk level',
        r'why warning',
        r'explain warning',
        r'what does this mean',
        r'tell me about the risk',
        r'risk explanation',
      ],
      VoiceIntent.hydrateReminder: [
        r'(?:i )?need water',
        r'hydrate',
        r'drink water',
        r'remind me to drink',
        r'water reminder',
        r'thirsty',
        r'drink something',
        r'hydration',
      ],
      VoiceIntent.startSos: [
        r'\b(?:sos|s\.o\.s\.)\b',
        r'help',
        r'emergency',
        r'panic',
        r'danger',
        r'save me',
        r'call for help',
        r'i need help',
        r'urgent',
      ],
      VoiceIntent.cancelSos: [
        r'cancel sos',
        r'cancel emergency',
        r'never mind',
        r'cancel help',
        r'stop sos',
        r'dismiss',
        r'cancel',
        r'abort',
      ],
      VoiceIntent.openCommunity: [
        r'open community',
        r'show community',
        r'go to community',
        r'community',
        r'social',
        r'friends',
        r'family',
      ],
      VoiceIntent.openDevices: [
        r'open devices',
        r'show devices',
        r'go to devices',
        r'devices',
        r'settings',
        r'connections',
        r'bluetooth',
      ],
    },
    'hi': {
      VoiceIntent.checkStatus: [
        r'मेरी सेहत कैसी है',
        r'मैं कैसा हूँ',
        r'स्थिति क्या है',
        r'हेल्थ चेक',
        r'मेरा स्वास्थ्य',
      ],
      VoiceIntent.explainRisk: [
        r'रिस्क क्या है',
        r'खतरा क्यों है',
        r'चेतावनी क्यों',
        r'रिस्क समझाओ',
        r'अलर्ट क्यों',
      ],
      VoiceIntent.hydrateReminder: [
        r'पानी पिलाओ',
        r'पानी चाहिए',
        r'प्यास लगी है',
        r'जल याद दिलाओ',
        r'हाइड्रेट',
      ],
      VoiceIntent.startSos: [
        r'मदद चाहिए',
        r'बचाओ',
        r'आपातकालीन',
        r'खतरा',
        r'एसओएस',
        r'हेल्प',
      ],
      VoiceIntent.cancelSos: [
        r'कैंसिल करो',
        r'रुको',
        r'जरूरत नहीं',
        r'मत करो',
        r'बंद करो',
      ],
      VoiceIntent.openCommunity: [
        r'कम्युनिटी खोलो',
        r'सोशल',
        r'दोस्त',
        r'परिवार',
      ],
      VoiceIntent.openDevices: [
        r'डिवाइस खोलो',
        r'सेटिंग्स',
        r'कनेक्शन',
        r'ब्लूटूथ',
      ],
    },
  };

  /// Parse intent from transcript using locale-specific patterns
  VoiceIntent parseIntent(String transcript, {String locale = 'en'}) {
    final normalizedTranscript = transcript.toLowerCase().trim();
    
    // Get patterns for locale, fallback to English
    final patterns = _localePatterns[locale] ?? _localePatterns['en'];
    if (patterns == null) {
      return VoiceIntent.unknown;
    }

    // Check each intent's patterns
    for (final entry in patterns.entries) {
      final intent = entry.key;
      final keywords = entry.value;

      for (final pattern in keywords) {
        try {
          final regex = RegExp(pattern, caseSensitive: false);
          if (regex.hasMatch(normalizedTranscript)) {
            return intent;
          }
        } catch (e) {
          // Skip invalid regex patterns
          continue;
        }
      }
    }

    return VoiceIntent.unknown;
  }

  /// Extract confidence score for parsed intent (0.0 to 1.0)
  double getIntentConfidence(String transcript, VoiceIntent intent, {String locale = 'en'}) {
    final normalizedTranscript = transcript.toLowerCase().trim();
    final patterns = _localePatterns[locale] ?? _localePatterns['en'];
    
    if (patterns == null || !patterns.containsKey(intent)) {
      return 0.0;
    }

    final keywords = patterns[intent]!;
    int matchCount = 0;

    for (final pattern in keywords) {
      try {
        final regex = RegExp(pattern, caseSensitive: false);
        if (regex.hasMatch(normalizedTranscript)) {
          matchCount++;
        }
      } catch (e) {
        continue;
      }
    }

    // Simple confidence based on number of matching patterns
    return matchCount / keywords.length;
  }

  /// Get all possible intents with their confidence scores
  Map<VoiceIntent, double> getAllIntentConfidences(String transcript, {String locale = 'en'}) {
    final patterns = _localePatterns[locale] ?? _localePatterns['en'];
    if (patterns == null) {
      return {};
    }

    final results = <VoiceIntent, double>{};
    for (final intent in patterns.keys) {
      results[intent] = getIntentConfidence(transcript, intent, locale: locale);
    }

    return results;
  }

  /// Check if transcript contains emergency keywords
  bool isEmergencyKeyword(String transcript, {String locale = 'en'}) {
    final intent = parseIntent(transcript, locale: locale);
    return intent == VoiceIntent.startSos;
  }

  /// Check if transcript contains cancellation keywords
  bool isCancellationKeyword(String transcript, {String locale = 'en'}) {
    final intent = parseIntent(transcript, locale: locale);
    return intent == VoiceIntent.cancelSos;
  }

  /// Add custom patterns for a locale (extensibility)
  static void addCustomPatterns(String locale, Map<VoiceIntent, List<String>> patterns) {
    final existing = _localePatterns[locale] ?? {};
    _localePatterns[locale] = {
      ...existing,
      ...patterns,
    };
  }

  /// Get supported locales
  static List<String> getSupportedLocales() {
    return _localePatterns.keys.toList();
  }

  /// Check if locale is supported
  static bool isLocaleSupported(String locale) {
    return _localePatterns.containsKey(locale);
  }
}

class MockData {
  // TODO(sameer): Replace with context.watch<VitalsProvider>().latest
  static int heartRate = 72;
  static int spO2 = 98;
  static double bodyTemp = 36.6;
  static int steps = 8432;
  
  // TODO(sameer): Replace with context.watch<RiskProvider>().currentRisk
  static String riskTier = 'low';
  static String riskExplanation = 'All vitals within normal range';
  
  // TODO(sameer): Replace with context.watch<EnvironmentProvider>().current
  static double temperature = 32.0;
  static int humidity = 65;
  static int aqi = 42;
  static int gasLevel = 120;
  
  // TODO(sanjeevi): Replace with context.watch<PuckProvider>().batteryLevel
  static int puckBattery = 85;
  
  // TODO(salman): Replace with context.watch<WatchProvider>().connectionState
  static bool watchConnected = true;
  static int watchBattery = 78;
}

import 'package:intl/intl.dart';

class Formatters {
  static final DateFormat timeFormat = DateFormat('HH:mm');
  static final DateFormat dateFormat = DateFormat('MMM dd, yyyy');
  static final DateFormat dateTimeFormat = DateFormat('MMM dd, HH:mm');
  
  static String formatHeartRate(int value) => '$value bpm';
  static String formatSpO2(int value) => '$value%';
  static String formatTemperature(double value) => '${value.toStringAsFixed(1)}°C';
  static String formatSteps(int value) => value >= 1000 ? '${(value / 1000).toStringAsFixed(1)}k' : '$value';
  static String formatPercentage(int value) => '$value%';
  static String formatAQI(int value) => '$value AQI';
}

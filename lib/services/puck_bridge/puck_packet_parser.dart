import 'dart:convert';
import 'dart:typed_data';
import 'puck_telemetry_frame.dart';

class PuckPacketParser {
  /// Parse raw byte string payload from BLE characteristic into structured frame
  /// Handles both JSON and binary C-struct formats
  static PuckTelemetryFrame? parsePayload(Uint8List rawBytes) {
    if (rawBytes.isEmpty) {
      return null;
    }

    // Try JSON parsing first
    try {
      final jsonString = utf8.decode(rawBytes);
      final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
      return PuckTelemetryFrame.fromJson(jsonMap);
    } catch (e) {
      // JSON parsing failed, try binary format
      return _parseBinaryPayload(rawBytes);
    }
  }

  /// Parse binary C-struct format
  /// Binary layout (little-endian):
  /// Bytes 0-1: int16 temperature * 100
  /// Bytes 2-3: uint16 humidity * 100  
  /// Bytes 4-5: uint16 gas trend
  /// Byte 6: uint8 battery level
  /// Byte 7: uint8 charging status (0/1)
  static PuckTelemetryFrame? _parseBinaryPayload(Uint8List rawBytes) {
    if (rawBytes.length < 8) {
      return null; // Minimum binary payload size
    }

    try {
      final byteData = ByteData.sublistView(rawBytes);
      
      // Parse temperature (int16, little-endian, divided by 100)
      final tempRaw = byteData.getInt16(0, Endian.little);
      final temp = tempRaw / 100.0;

      // Parse humidity (uint16, little-endian, divided by 100)
      final humidityRaw = byteData.getUint16(2, Endian.little);
      final humidity = humidityRaw / 100.0;

      // Parse gas trend (uint16, little-endian)
      final gas = byteData.getUint16(4, Endian.little);

      // Parse battery level (uint8)
      final battery = byteData.getUint8(6);

      // Parse charging status (uint8, 0 = not charging, 1 = charging)
      final charging = byteData.getUint8(7) == 1;

      return PuckTelemetryFrame(
        timestamp: DateTime.now(),
        ambientTemp: temp,
        ambientHumidity: humidity,
        gasTrendRaw: gas,
        baroPressure: 1013.25, // Default value for binary format
        batteryLevel: battery,
        isCharging: charging,
      );
    } catch (e) {
      return null; // Binary parsing failed
    }
  }

  /// Convert telemetry frame to binary payload for transmission
  /// Uses the same C-struct format as above
  static Uint8List? frameToBinary(PuckTelemetryFrame frame) {
    try {
      final byteData = ByteData(8);
      
      // Temperature: int16 * 100
      final tempEncoded = (frame.ambientTemp * 100).toInt();
      byteData.setInt16(0, tempEncoded, Endian.little);

      // Humidity: uint16 * 100
      final humidityEncoded = (frame.ambientHumidity * 100).toInt();
      byteData.setUint16(2, humidityEncoded, Endian.little);

      // Gas trend: uint16
      byteData.setUint16(4, frame.gasTrendRaw, Endian.little);

      // Battery: uint8
      byteData.setUint8(6, frame.batteryLevel);

      // Charging: uint8
      byteData.setUint8(7, frame.isCharging ? 1 : 0);

      return byteData.buffer.asUint8List();
    } catch (e) {
      return null;
    }
  }

  /// Convert telemetry frame to JSON payload for transmission
  static String? frameToJson(PuckTelemetryFrame frame) {
    try {
      return jsonEncode(frame.toJson());
    } catch (e) {
      return null;
    }
  }

  /// Validate packet integrity
  static bool isValidPacket(Uint8List rawBytes) {
    if (rawBytes.isEmpty) return false;
    
    // Check if it looks like JSON (starts with '{')
    if (rawBytes[0] == 0x7B) {
      try {
        final jsonString = utf8.decode(rawBytes);
        jsonDecode(jsonString);
        return true;
      } catch (e) {
        return false;
      }
    }
    
    // Check if it matches binary format size
    return rawBytes.length >= 8;
  }

  /// Get packet type information
  static String getPacketType(Uint8List rawBytes) {
    if (rawBytes.isEmpty) return 'empty';
    if (rawBytes[0] == 0x7B) return 'json';
    if (rawBytes.length >= 8) return 'binary';
    return 'unknown';
  }
}

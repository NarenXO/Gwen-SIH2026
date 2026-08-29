import 'package:flutter/material.dart';
import '../providers/gwen_app_state.dart';
import 'privacy_center_screen.dart';

class DevicePanelScreen extends StatefulWidget {
  final GwenAppState appState;

  const DevicePanelScreen({
    Key? key,
    required this.appState,
  }) : super(key: key);

  @override
  State<DevicePanelScreen> createState() => _DevicePanelScreenState();
}

class _DevicePanelScreenState extends State<DevicePanelScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        elevation: 0,
        title: const Text(
          'Device Panel',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWatchSection(),
            const SizedBox(height: 24),
            _buildPuckSection(),
            const SizedBox(height: 24),
            _buildConnectionActions(),
            const SizedBox(height: 24),
            _buildPrivacyAction(),
          ],
        ),
      ),
    );
  }

  Widget _buildWatchSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.appState.isWatchConnected
              ? Colors.green.withOpacity(0.3)
              : Colors.red.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.watch,
                color: widget.appState.isWatchConnected
                    ? Colors.green
                    : Colors.red,
                size: 32,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Galaxy Watch 4',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      widget.appState.isWatchConnected
                          ? 'Connected'
                          : 'Disconnected',
                      style: TextStyle(
                        color: widget.appState.isWatchConnected
                            ? Colors.green
                            : Colors.red,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green, width: 1),
                ),
                child: const Text(
                  '85%',
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildWatchMetric('Battery', '85%', Icons.battery_full),
              const SizedBox(width: 12),
              _buildWatchMetric('Signal', 'Strong', Icons.signal_cellular_4_bar),
              const SizedBox(width: 12),
              _buildWatchMetric('Last Sync', '30s', Icons.sync),
            ],
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text(
              'Health Connect',
              style: TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              'Permissions granted',
              style: TextStyle(color: Colors.grey[400]),
            ),
            value: true,
            onChanged: (value) {
              // Toggle Health Connect
            },
            activeColor: const Color(0xFF00B4D8),
          ),
        ],
      ),
    );
  }

  Widget _buildWatchMetric(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: Colors.grey[400],
              size: 20,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPuckSection() {
    final puckData = widget.appState.latestPuckTelemetry;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.appState.isPuckConnected
              ? Colors.green.withOpacity(0.3)
              : Colors.red.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.devices,
                color: widget.appState.isPuckConnected
                    ? Colors.green
                    : Colors.red,
                size: 32,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GWEN Puck',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      widget.appState.isPuckConnected
                          ? 'Connected via BLE'
                          : 'Disconnected',
                      style: TextStyle(
                        color: widget.appState.isPuckConnected
                            ? Colors.green
                            : Colors.red,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: puckData?.isCharging == true
                      ? Colors.green.withOpacity(0.2)
                      : Colors.grey.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: puckData?.isCharging == true
                        ? Colors.green
                        : Colors.grey,
                    width: 1,
                  ),
                ),
                child: Text(
                  puckData?.batteryLevel != null
                      ? '${puckData!.batteryLevel}%'
                      : '--',
                  style: TextStyle(
                    color: puckData?.isCharging == true
                        ? Colors.green
                        : Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildPuckMetric('Charging', puckData?.isCharging == true ? 'Yes' : 'No', Icons.power),
              const SizedBox(width: 12),
              _buildPuckMetric('Solar', 'Active', Icons.solar_power),
              const SizedBox(width: 12),
              _buildPuckMetric('Sensors', 'OK', Icons.sensors),
            ],
          ),
          const SizedBox(height: 16),
          if (puckData != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sensor Diagnostics',
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildSensorStatus('DHT22', true),
                      const SizedBox(width: 8),
                      _buildSensorStatus('MQ-135', true),
                      const SizedBox(width: 8),
                      _buildSensorStatus('BMP280', true),
                      const SizedBox(width: 8),
                      _buildSensorStatus('MAX30102', false),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPuckMetric(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: Colors.grey[400],
              size: 20,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSensorStatus(String sensor, bool isOk) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: isOk 
              ? Colors.green.withOpacity(0.2)
              : Colors.red.withOpacity(0.2),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isOk ? Colors.green : Colors.red,
            width: 1,
          ),
        ),
        child: Text(
          sensor,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isOk ? Colors.green : Colors.red,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildConnectionActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Connection Actions',
          style: TextStyle(
            color: Colors.grey[400],
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: widget.appState.isWatchConnected
                    ? () => widget.appState.disconnectWatch()
                    : () => widget.appState.connectWatch(),
                icon: Icon(
                  widget.appState.isWatchConnected
                      ? Icons.bluetooth_disabled
                      : Icons.bluetooth,
                ),
                label: Text(
                  widget.appState.isWatchConnected
                      ? 'Disconnect Watch'
                      : 'Connect Watch',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.appState.isWatchConnected
                      ? Colors.red
                      : const Color(0xFF00B4D8),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: widget.appState.isPuckConnected
                    ? () => widget.appState.disconnectPuck()
                    : () => widget.appState.connectPuck(),
                icon: Icon(
                  widget.appState.isPuckConnected
                      ? Icons.link_off
                      : Icons.link,
                ),
                label: Text(
                  widget.appState.isPuckConnected
                      ? 'Disconnect Puck'
                      : 'Connect Puck',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.appState.isPuckConnected
                      ? Colors.red
                      : const Color(0xFF00B4D8),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPrivacyAction() {
    return OutlinedButton.icon(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PrivacyCenterScreen(appState: widget.appState),
          ),
        );
      },
      icon: const Icon(Icons.privacy_tip),
      label: const Text('Privacy Settings'),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF00B4D8),
        side: const BorderSide(color: Color(0xFF00B4D8)),
        minimumSize: const Size(double.infinity, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}

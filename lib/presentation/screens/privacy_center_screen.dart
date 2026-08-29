import 'package:flutter/material.dart';
import '../providers/gwen_app_state.dart';

class PrivacyCenterScreen extends StatefulWidget {
  final GwenAppState appState;

  const PrivacyCenterScreen({
    Key? key,
    required this.appState,
  }) : super(key: key);

  @override
  State<PrivacyCenterScreen> createState() => _PrivacyCenterScreenState();
}

class _PrivacyCenterScreenState extends State<PrivacyCenterScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        elevation: 0,
        title: const Text(
          'Privacy Center',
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
            _buildPrivacyOverview(),
            const SizedBox(height: 24),
            _buildGrokToggle(),
            const SizedBox(height: 24),
            _buildDataRetentionToggle(),
            const SizedBox(height: 24),
            _buildSosBroadcastToggle(),
            const SizedBox(height: 24),
            _buildPrivacyPolicySection(),
          ],
        ),
      ),
    );
  }

  Widget _buildPrivacyOverview() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF00B4D8).withOpacity(0.2),
            Colors.white.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF00B4D8).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.security,
                color: const Color(0xFF00B4D8),
                size: 32,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Your Data, Your Control',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'GWEN is designed with privacy-first principles. Your health data stays on your device by default.',
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrokToggle() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.cloud,
                color: Colors.orange[400],
                size: 24,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Grok Online Integration',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Use Grok for enhanced AI responses. Only summarized risk data is shared, never raw vitals.',
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text(
              'Enable Grok Online',
              style: TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              widget.appState.grokOptIn ? 'Currently using Grok' : 'Using Qwen Offline',
              style: TextStyle(
                color: widget.appState.grokOptIn 
                    ? Colors.orange[400]
                    : Colors.grey[400],
              ),
            ),
            value: widget.appState.grokOptIn,
            onChanged: (value) {
              widget.appState.toggleGrokOptIn();
            },
            activeColor: Colors.orange[400],
          ),
        ],
      ),
    );
  }

  Widget _buildDataRetentionToggle() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.storage,
                color: const Color(0xFF00B4D8),
                size: 24,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Raw Vitals Retention',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Keep raw sensor data on device for analysis and baseline improvement.',
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text(
              'Store Raw Vitals',
              style: TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              widget.appState.rawVitalsRetention 
                  ? 'Data will be stored locally' 
                  : 'Only processed data stored',
              style: TextStyle(
                color: widget.appState.rawVitalsRetention 
                    ? const Color(0xFF00B4D8)
                    : Colors.grey[400],
              ),
            ),
            value: widget.appState.rawVitalsRetention,
            onChanged: (value) {
              widget.appState.toggleRawVitalsRetention();
            },
            activeColor: const Color(0xFF00B4D8),
          ),
        ],
      ),
    );
  }

  Widget _buildSosBroadcastToggle() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.emergency,
                color: const Color(0xFFE63946),
                size: 24,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'SOS Cloud Broadcasting',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Share SOS alerts with emergency contacts via cloud services when available.',
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text(
              'Cloud SOS Broadcast',
              style: TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              widget.appState.sosCloudBroadcast 
                  ? 'SOS will use cloud when available' 
                  : 'Local only (SMS + Mesh)',
              style: TextStyle(
                color: widget.appState.sosCloudBroadcast 
                    ? const Color(0xFFE63946)
                    : Colors.grey[400],
              ),
            ),
            value: widget.appState.sosCloudBroadcast,
            onChanged: (value) {
              widget.appState.toggleSosCloudBroadcast();
            },
            activeColor: const Color(0xFFE63946),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyPolicySection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.description,
                color: Colors.grey[400],
                size: 24,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Privacy Policy',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Last updated: January 2024',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: () {
              // Show full privacy policy
            },
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('View Full Privacy Policy'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF00B4D8),
            ),
          ),
        ],
      ),
    );
  }
}

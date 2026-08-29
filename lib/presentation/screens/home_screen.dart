import 'package:flutter/material.dart';
import '../providers/gwen_app_state.dart';
import '../widgets/risk_badge_widget.dart';
import '../widgets/vitals_card_widget.dart';
import '../widgets/environment_card_widget.dart';
import '../widgets/sos_countdown_overlay.dart';

class HomeScreen extends StatefulWidget {
  final GwenAppState appState;

  const HomeScreen({
    Key? key,
    required this.appState,
  }) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: SosOverlayManager(
          showOverlay: widget.appState.sosActive,
          onSosConfirmed: () {
            // Handle SOS confirmation
            print('SOS Confirmed');
          },
          onSosCancelled: () {
            widget.appState.cancelSOS();
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopBar(),
                const SizedBox(height: 24),
                _buildVitalsStrip(),
                const SizedBox(height: 16),
                _buildEnvironmentStrip(),
                const SizedBox(height: 16),
                _buildGuidanceCard(),
                const SizedBox(height: 80), // Space for FAB
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: _buildSosButton(),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        // Gwen Avatar placeholder
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                widget.appState.riskColor == '#00B4D8'
                    ? const Color(0xFF00B4D8)
                    : widget.appState.riskColor == '#FFB703'
                        ? const Color(0xFFFFB703)
                        : const Color(0xFFE63946),
                Colors.white.withOpacity(0.5),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: widget.appState.riskColor == '#00B4D8'
                    ? const Color(0xFF00B4D8).withOpacity(0.3)
                    : widget.appState.riskColor == '#FFB703'
                        ? const Color(0xFFFFB703).withOpacity(0.3)
                        : const Color(0xFFE63946).withOpacity(0.3),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Icon(
            Icons.person,
            color: Colors.white,
            size: 32,
          ),
        ),
        const SizedBox(width: 16),
        
        // Current Risk Badge
        Expanded(
          child: widget.appState.currentRiskAssessment != null
              ? RiskBadgeWidget(
                  tier: widget.appState.currentRiskAssessment!.tier,
                  customText: widget.appState.riskText,
                  size: 28,
                )
              : RiskBadgeWidget(
                  tier: RiskTier.green,
                  customText: 'UNKNOWN',
                  size: 28,
                ),
        ),
      ],
    );
  }

  Widget _buildVitalsStrip() {
    final vitals = widget.appState.latestWatchVitals;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vitals',
          style: TextStyle(
            color: Colors.grey[400],
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              VitalsCardWidget(
                title: 'Heart Rate',
                value: vitals?.heartRate?.toStringAsFixed(0) ?? '--',
                unit: 'bpm',
                timestamp: '30s ago',
                trend: Trend.neutral,
                icon: Icons.favorite,
                accentColor: const Color(0xFFE63946),
              ),
              const SizedBox(width: 12),
              VitalsCardWidget(
                title: 'SpO2',
                value: vitals?.spo2?.toStringAsFixed(0) ?? '--',
                unit: '%',
                timestamp: '30s ago',
                trend: Trend.neutral,
                icon: Icons.air,
                accentColor: const Color(0xFF00B4D8),
              ),
              const SizedBox(width: 12),
              VitalsCardWidget(
                title: 'Activity',
                value: vitals?.activityLevel.name.toUpperCase() ?? '--',
                timestamp: '30s ago',
                trend: Trend.neutral,
                icon: Icons.directions_run,
                accentColor: const Color(0xFFFFB703),
              ),
              const SizedBox(width: 12),
              VitalsCardWidget(
                title: 'Sleep',
                value: 'Normal',
                timestamp: '2h ago',
                trend: Trend.neutral,
                icon: Icons.bedtime,
                accentColor: Colors.purple,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEnvironmentStrip() {
    final puckData = widget.appState.latestPuckTelemetry;
    
    return EnvironmentCardWidget(
      temperature: puckData?.ambientTemp ?? 25.0,
      humidity: puckData?.ambientHumidity ?? 50.0,
      gasTrend: puckData?.gasTrendRaw ?? 100,
      pressure: puckData?.baroPressure,
      timestamp: '1m ago',
    );
  }

  Widget _buildGuidanceCard() {
    final guidance = widget.appState.currentRiskAssessment?.guidanceText ?? 
        'Stay aware of your surroundings and rest if needed.';
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.appState.riskColor == '#00B4D8'
                ? const Color(0xFF00B4D8).withOpacity(0.2)
                : widget.appState.riskColor == '#FFB703'
                    ? const Color(0xFFFFB703).withOpacity(0.2)
                    : const Color(0xFFE63946).withOpacity(0.2),
            Colors.white.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.appState.riskColor == '#00B4D8'
              ? const Color(0xFF00B4D8)
              : widget.appState.riskColor == '#FFB703'
                  ? const Color(0xFFFFB703)
                  : const Color(0xFFE63946),
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            color: widget.appState.riskColor == '#00B4D8'
                ? const Color(0xFF00B4D8)
                : widget.appState.riskColor == '#FFB703'
                    ? const Color(0xFFFFB703)
                    : const Color(0xFFE63946),
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              guidance,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSosButton() {
    return FloatingActionButton(
      onPressed: () {
        widget.appState.triggerSOS();
      },
      backgroundColor: const Color(0xFFE63946),
      child: const Icon(Icons.sos),
    );
  }
}

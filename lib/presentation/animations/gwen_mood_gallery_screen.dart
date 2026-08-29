import 'package:flutter/material.dart';
import 'gwen_mood_state.dart';
import 'gwen_character_widget.dart';
import '../../backend/risk_engine/risk_models.dart';

/// Interactive developer catalog screen for testing all GWEN mood states
class GwenMoodGalleryScreen extends StatefulWidget {
  const GwenMoodGalleryScreen({super.key});

  @override
  State<GwenMoodGalleryScreen> createState() => _GwenMoodGalleryScreenState();
}

class _GwenMoodGalleryScreenState extends State<GwenMoodGalleryScreen> {
  RiskTier _selectedRiskTier = RiskTier.green;
  PrimaryRisk _selectedPrimaryRisk = PrimaryRisk.none;
  bool _isVoiceActive = false;
  bool _isWatchConnected = true;
  bool _isPuckConnected = true;
  bool _isBatteryLow = false;
  GwenMood? _currentResolvedMood;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GWEN Mood Gallery'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showInfoDialog(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStateControls(),
            const SizedBox(height: 24),
            _buildResolvedMoodDisplay(),
            const SizedBox(height: 24),
            _buildMoodGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildStateControls() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'System State Controls',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
            // Risk Tier Selector
            const Text('Risk Tier:'),
            const SizedBox(height: 8),
            SegmentedButton<RiskTier>(
              segments: const [
                ButtonSegment(
                  value: RiskTier.green,
                  label: Text('GREEN'),
                  icon: Icon(Icons.check_circle, color: Colors.green),
                ),
                ButtonSegment(
                  value: RiskTier.amber,
                  label: Text('AMBER'),
                  icon: Icon(Icons.warning, color: Colors.orange),
                ),
                ButtonSegment(
                  value: RiskTier.red,
                  label: Text('RED'),
                  icon: Icon(Icons.error, color: Colors.red),
                ),
              ],
              selected: {_selectedRiskTier},
              onSelectionChanged: (Set<RiskTier> newSelection) {
                setState(() {
                  _selectedRiskTier = newSelection.first;
                  _updateResolvedMood();
                });
              },
            ),
            const SizedBox(height: 16),

            // Primary Risk Selector
            const Text('Primary Risk:'),
            const SizedBox(height: 8),
            DropdownButtonFormField<PrimaryRisk>(
              value: _selectedPrimaryRisk,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: PrimaryRisk.values.map((risk) {
                return DropdownMenuItem(
                  value: risk,
                  child: Text(_formatPrimaryRisk(risk)),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedPrimaryRisk = value!;
                  _updateResolvedMood();
                });
              },
            ),
            const SizedBox(height: 16),

            // Connection Toggles
            Row(
              children: [
                Expanded(
                  child: SwitchListTile(
                    title: const Text('Voice Active'),
                    value: _isVoiceActive,
                    onChanged: (value) {
                      setState(() {
                        _isVoiceActive = value;
                        _updateResolvedMood();
                      });
                    },
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: SwitchListTile(
                    title: const Text('Watch Connected'),
                    value: _isWatchConnected,
                    onChanged: (value) {
                      setState(() {
                        _isWatchConnected = value;
                        _updateResolvedMood();
                      });
                    },
                  ),
                ),
                Expanded(
                  child: SwitchListTile(
                    title: const Text('Puck Connected'),
                    value: _isPuckConnected,
                    onChanged: (value) {
                      setState(() {
                        _isPuckConnected = value;
                        _updateResolvedMood();
                      });
                    },
                  ),
                ),
              ],
            ),
            SwitchListTile(
              title: const Text('Battery Low'),
              value: _isBatteryLow,
              onChanged: (value) {
                setState(() {
                  _isBatteryLow = value;
                  _updateResolvedMood();
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResolvedMoodDisplay() {
    if (_currentResolvedMood == null) {
      return const SizedBox.shrink();
    }

    return Card(
      color: _getRiskTierColor(_selectedRiskTier).withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            GwenCharacterWidget(
              mood: _currentResolvedMood!,
              riskTier: _selectedRiskTier,
              size: 80,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Resolved Mood: ${getMoodDisplayName(_currentResolvedMood!)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Category: ${getMoodCategory(_currentResolvedMood!)}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Risk Tier: ${_selectedRiskTier.name.toUpperCase()}',
                    style: TextStyle(
                      fontSize: 14,
                      color: _getRiskTierColor(_selectedRiskTier),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoodGrid() {
    final categories = [
      'Baseline',
      'Risk & Alerts',
      'Interaction',
      'System & Hardware',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: categories.map((category) {
        final moods = getMoodsByCategory(category);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Text(
                category,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 0.8,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: moods.length,
              itemBuilder: (context, index) {
                final mood = moods[index];
                return _buildMoodCard(mood);
              },
            ),
            const SizedBox(height: 24),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildMoodCard(GwenMood mood) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: () => _showMoodDetail(mood),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GwenCharacterWidget(
                mood: mood,
                riskTier: _getDemoRiskTier(mood),
                size: 60,
              ),
              const SizedBox(height: 8),
              Text(
                getMoodDisplayName(mood),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  RiskTier _getDemoRiskTier(GwenMood mood) {
    switch (mood) {
      case GwenMood.emergency:
      case GwenMood.alert:
      case GwenMood.lowBattery:
      case GwenMood.error:
        return RiskTier.red;
      case GwenMood.worried:
      case GwenMood.curious:
      case GwenMood.hydrating:
        return RiskTier.amber;
      default:
        return RiskTier.green;
    }
  }

  Color _getRiskTierColor(RiskTier tier) {
    switch (tier) {
      case RiskTier.green:
        return Colors.green;
      case RiskTier.amber:
        return Colors.orange;
      case RiskTier.red:
        return Colors.red;
    }
  }

  String _formatPrimaryRisk(PrimaryRisk risk) {
    switch (risk) {
      case PrimaryRisk.heatStress:
        return 'Heat Stress';
      case PrimaryRisk.respiratory:
        return 'Respiratory Risk';
      case PrimaryRisk.cardio:
        return 'Cardio Strain';
      case PrimaryRisk.fatigue:
        return 'Fatigue / Exhaustion';
      case PrimaryRisk.none:
        return 'None';
    }
  }

  void _updateResolvedMood() {
    setState(() {
      _currentResolvedMood = resolveGwenMood(
        riskTier: _selectedRiskTier,
        primaryRisk: _selectedPrimaryRisk,
        isVoiceActive: _isVoiceActive,
        isWatchConnected: _isWatchConnected,
        isPuckConnected: _isPuckConnected,
        isBatteryLow: _isBatteryLow,
      );
    });
  }

  void _showMoodDetail(GwenMood mood) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(getMoodDisplayName(mood)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GwenCharacterWidget(
              mood: mood,
              riskTier: _getDemoRiskTier(mood),
              size: 120,
            ),
            const SizedBox(height: 16),
            Text('Category: ${getMoodCategory(mood)}'),
            const SizedBox(height: 8),
            Text('Type: ${_getMoodTypeDescription(mood)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _applyMoodPreset(mood);
            },
            child: const Text('Apply Preset'),
          ),
        ],
      ),
    );
  }

  String _getMoodTypeDescription(GwenMood mood) {
    if (isBaselineMood(mood)) return 'Normal operational state';
    if (isAlertMood(mood)) return 'Warning or emergency state';
    if (isSystemMood(mood)) return 'Hardware or system state';
    return 'Interactive state';
  }

  void _applyMoodPreset(GwenMood mood) {
    setState(() {
      // Apply reasonable presets for each mood
      _selectedRiskTier = _getDemoRiskTier(mood);
      _isVoiceActive = false;
      _isWatchConnected = true;
      _isPuckConnected = true;
      _isBatteryLow = false;

      switch (mood) {
        case GwenMood.listening:
          _isVoiceActive = true;
          _selectedPrimaryRisk = PrimaryRisk.none;
          break;
        case GwenMood.lowBattery:
          _isBatteryLow = true;
          _selectedPrimaryRisk = PrimaryRisk.none;
          break;
        case GwenMood.searchingWatch:
          _isWatchConnected = false;
          _isPuckConnected = false;
          _selectedPrimaryRisk = PrimaryRisk.none;
          break;
        case GwenMood.offlineMesh:
          _isPuckConnected = false;
          _selectedPrimaryRisk = PrimaryRisk.none;
          break;
        case GwenMood.emergency:
          _selectedPrimaryRisk = PrimaryRisk.respiratory;
          break;
        case GwenMood.worried:
          _selectedPrimaryRisk = PrimaryRisk.heatStress;
          break;
        case GwenMood.hydrating:
          _selectedPrimaryRisk = PrimaryRisk.heatStress;
          break;
        default:
          _selectedPrimaryRisk = PrimaryRisk.none;
      }

      _updateResolvedMood();
    });
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About GWEN Mood Gallery'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'This interactive gallery allows you to test all 20 GWEN character mood states.',
              ),
              SizedBox(height: 16),
              Text(
                'Features:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('• Adjust system state controls to see mood resolution'),
              Text('• View all moods organized by category'),
              Text('• Click on any mood to see details and apply presets'),
              Text('• Test aura effects for different risk tiers'),
              SizedBox(height: 16),
              Text(
                'The character displays dynamic glowing auras based on risk tier:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('• GREEN: Soft Teal aura with gentle breathing'),
              Text('• AMBER: Slow pulsing Amber aura'),
              Text('• RED: Rapid pulsing Red aura with shake effect'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _updateResolvedMood();
  }
}

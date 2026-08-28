import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/mock_data.dart';

class GwenMoodDisplay extends StatefulWidget {
  const GwenMoodDisplay({super.key});

  @override
  State<GwenMoodDisplay> createState() => _GwenMoodDisplayState();
}

class _GwenMoodDisplayState extends State<GwenMoodDisplay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    // TODO(sameer): Replace with context.watch<RiskProvider>().currentRiskTier
    final riskTier = MockData.riskTier;
    final baseColor = _getRiskColor(riskTier);

    _colorAnimation = ColorTween(
      begin: baseColor.withOpacity(0.7),
      end: baseColor.withOpacity(0.9),
    ).animate(_animationController);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Color _getRiskColor(String riskTier) {
    switch (riskTier.toLowerCase()) {
      case 'low':
        return AppColors.primary;
      case 'moderate':
        return AppColors.warning;
      case 'high':
        return AppColors.danger;
      default:
        return AppColors.primary;
    }
  }

  String _getMoodText(String riskTier) {
    switch (riskTier.toLowerCase()) {
      case 'low':
        return 'Gwen is happy';
      case 'moderate':
        return 'Gwen is concerned';
      case 'high':
        return 'Gwen is worried';
      default:
        return 'Gwen is happy';
    }
  }

  @override
  Widget build(BuildContext context) {
    // TODO(sameer): Replace with context.watch<RiskProvider>().currentRiskTier
    final riskTier = MockData.riskTier;
    final moodText = _getMoodText(riskTier);

    return Column(
      children: [
        AnimatedBuilder(
          animation: _colorAnimation,
          builder: (context, child) {
            return CircleAvatar(
              radius: 100,
              backgroundColor: _colorAnimation.value,
              child: const Icon(
                Icons.face,
                size: 80,
                color: AppColors.textPrimary,
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.s16),
        Text(
          moodText,
          style: AppTypography.title,
        ),
      ],
    );
  }
}

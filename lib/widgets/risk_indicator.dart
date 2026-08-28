import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/constants.dart';
import '../utils/mock_data.dart';

class RiskIndicator extends StatelessWidget {
  const RiskIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO(sameer): Replace with context.watch<RiskProvider>().currentRisk
    final riskTier = MockData.riskTier;
    final riskExplanation = MockData.riskExplanation;

    final (riskColor, riskText) = _getRiskInfo(riskTier);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s24,
        vertical: AppSpacing.s16,
      ),
      decoration: BoxDecoration(
        color: riskColor.withOpacity(0.2),
        borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
        border: Border.all(color: riskColor, width: 2),
      ),
      child: Column(
        children: [
          Text(
            riskText,
            style: AppTypography.headline.copyWith(color: riskColor),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            riskExplanation,
            style: AppTypography.body.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  (Color, String) _getRiskInfo(String riskTier) {
    switch (riskTier.toLowerCase()) {
      case 'low':
        return (AppColors.primary, AppStrings.lowRisk);
      case 'moderate':
        return (AppColors.warning, AppStrings.moderateRisk);
      case 'high':
        return (AppColors.danger, AppStrings.highRisk);
      default:
        return (AppColors.primary, AppStrings.lowRisk);
    }
  }
}

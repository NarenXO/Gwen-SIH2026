import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/constants.dart';

class BaselineStatusBadge extends StatelessWidget {
  final int currentDay;
  final int totalDays;

  const BaselineStatusBadge({
    this.currentDay = 3,
    this.totalDays = 7,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final progress = currentDay / totalDays;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 50,
            height: 50,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  backgroundColor: AppColors.outline,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                  strokeWidth: 4,
                ),
                Text(
                  '$currentDay/$totalDays',
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.stillLearning,
                  style: AppTypography.title,
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  '${AppStrings.dayCount} $currentDay ${AppStrings.of} $totalDays',
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

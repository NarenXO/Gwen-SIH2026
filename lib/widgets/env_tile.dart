import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

class EnvTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const EnvTile({
    required this.icon,
    required this.value,
    required this.label,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: AppColors.info,
            size: AppSpacing.iconMedium,
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            value,
            style: AppTypography.title,
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            label,
            style: AppTypography.caption,
          ),
        ],
      ),
    );
  }
}

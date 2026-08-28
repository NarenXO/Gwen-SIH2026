import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/constants.dart';

class QuickActionGrid extends StatelessWidget {
  const QuickActionGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppSpacing.s16,
      crossAxisSpacing: AppSpacing.s16,
      childAspectRatio: 1.2,
      children: [
        _QuickActionButton(
          icon: Icons.mic,
          label: AppStrings.voice,
          onTap: () => context.push('/voice'),
        ),
        _QuickActionButton(
          icon: Icons.emergency,
          label: AppStrings.sos,
          onTap: () => context.push('/emergency'),
          color: AppColors.danger,
        ),
        _QuickActionButton(
          icon: Icons.radio,
          label: AppStrings.meshtastic,
          onTap: () => context.push('/community/meshtastic'),
        ),
        _QuickActionButton(
          icon: Icons.people,
          label: AppStrings.community,
          onTap: () => context.push('/community'),
        ),
        _QuickActionButton(
          icon: Icons.alarm,
          label: AppStrings.reminders,
          onTap: () => context.push('/reminders'),
        ),
        _QuickActionButton(
          icon: Icons.cloud,
          label: AppStrings.environment,
          onTap: () => context.push('/environment'),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final buttonColor = color ?? AppColors.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: BoxDecoration(
                color: buttonColor.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: buttonColor,
                size: AppSpacing.iconLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              label,
              style: AppTypography.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

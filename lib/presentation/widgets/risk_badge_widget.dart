import 'package:flutter/material.dart';
import '../../backend/risk_engine/risk_models.dart';

class RiskBadgeWidget extends StatelessWidget {
  final RiskTier tier;
  final String? customText;
  final double? size;
  final bool showLabel;

  const RiskBadgeWidget({
    Key? key,
    required this.tier,
    this.customText,
    this.size,
    this.showLabel = true,
  }) : super(key: key);

  Color _getRiskColor() {
    switch (tier) {
      case RiskTier.green:
        return const Color(0xFF00B4D8); // Teal
      case RiskTier.amber:
        return const Color(0xFFFFB703); // Amber
      case RiskTier.red:
        return const Color(0xFFE63946); // Red
    }
  }

  String _getRiskText() {
    if (customText != null) return customText!;
    return tier.name.toUpperCase();
  }

  String _getRiskLabel() {
    switch (tier) {
      case RiskTier.green:
        return 'Normal';
      case RiskTier.amber:
        return 'Warning';
      case RiskTier.red:
        return 'Critical';
    }
  }

  @override
  Widget build(BuildContext context) {
    final riskColor = _getRiskColor();
    final riskText = _getRiskText();
    final badgeSize = size ?? 24.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: riskColor.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: riskColor, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: badgeSize,
            height: badgeSize,
            decoration: BoxDecoration(
              color: riskColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: riskColor.withOpacity(0.4),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          if (showLabel) ...[
            const SizedBox(width: 8),
            Text(
              riskText,
              style: TextStyle(
                color: riskColor,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Small version for compact spaces
class SmallRiskBadge extends StatelessWidget {
  final RiskTier tier;

  const SmallRiskBadge({
    Key? key,
    required this.tier,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return RiskBadgeWidget(
      tier: tier,
      size: 16,
      showLabel: false,
    );
  }
}

// Large version for headers
class LargeRiskBadge extends StatelessWidget {
  final RiskTier tier;
  final String? customText;

  const LargeRiskBadge({
    Key? key,
    required this.tier,
    this.customText,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return RiskBadgeWidget(
      tier: tier,
      customText: customText,
      size: 32,
      showLabel: true,
    );
  }
}

import 'package:flutter/material.dart';
import '../theme/app_spacing.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import '../utils/mock_data.dart';
import 'vital_card.dart';

class VitalsStrip extends StatelessWidget {
  const VitalsStrip({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO(sameer): Replace with context.watch<VitalsProvider>().latest
    final heartRate = MockData.heartRate;
    final spO2 = MockData.spO2;
    final bodyTemp = MockData.bodyTemp;
    final steps = MockData.steps;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      child: Row(
        children: [
          VitalCard(
            icon: Icons.favorite,
            label: AppStrings.heartRate,
            value: heartRate.toString(),
            unit: 'bpm',
          ),
          const SizedBox(width: AppSpacing.s12),
          VitalCard(
            icon: Icons.air,
            label: AppStrings.spO2,
            value: spO2.toString(),
            unit: '%',
          ),
          const SizedBox(width: AppSpacing.s12),
          VitalCard(
            icon: Icons.thermostat,
            label: AppStrings.bodyTemp,
            value: bodyTemp.toStringAsFixed(1),
            unit: '°C',
          ),
          const SizedBox(width: AppSpacing.s12),
          VitalCard(
            icon: Icons.directions_walk,
            label: AppStrings.steps,
            value: Formatters.formatSteps(steps),
            unit: '',
          ),
        ],
      ),
    );
  }
}

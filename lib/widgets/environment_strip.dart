import 'package:flutter/material.dart';
import '../theme/app_spacing.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import '../utils/mock_data.dart';
import 'env_tile.dart';

class EnvironmentStrip extends StatelessWidget {
  const EnvironmentStrip({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO(sameer): Replace with context.watch<EnvironmentProvider>().current
    final temperature = MockData.temperature;
    final humidity = MockData.humidity;
    final aqi = MockData.aqi;
    final gasLevel = MockData.gasLevel;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      child: Row(
        children: [
          Expanded(
            child: EnvTile(
              icon: Icons.thermostat,
              value: Formatters.formatTemperature(temperature),
              label: AppStrings.temperature,
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: EnvTile(
              icon: Icons.water_drop,
              value: Formatters.formatPercentage(humidity),
              label: AppStrings.humidity,
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: EnvTile(
              icon: Icons.air,
              value: Formatters.formatAQI(aqi),
              label: AppStrings.aqi,
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: EnvTile(
              icon: Icons.sensors,
              value: gasLevel.toString(),
              label: AppStrings.indoorAirIndicator,
            ),
          ),
        ],
      ),
    );
  }
}

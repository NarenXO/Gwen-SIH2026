import 'package:flutter/material.dart';

class EnvironmentCardWidget extends StatelessWidget {
  final double temperature;
  final double humidity;
  final int gasTrend;
  final double? pressure;
  final String? timestamp;
  final VoidCallback? onTap;

  const EnvironmentCardWidget({
    Key? key,
    required this.temperature,
    required this.humidity,
    required this.gasTrend,
    this.pressure,
    this.timestamp,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.thermostat_outlined,
                  color: Colors.orange[400],
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Environment',
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (timestamp != null)
                  Text(
                    timestamp!,
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _EnvironmentMetric(
                    label: 'Temp',
                    value: temperature.toStringAsFixed(1),
                    unit: '°C',
                    icon: Icons.thermostat,
                    iconColor: Colors.orange[400],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _EnvironmentMetric(
                    label: 'Humidity',
                    value: humidity.toStringAsFixed(0),
                    unit: '%',
                    icon: Icons.water_drop,
                    iconColor: Colors.blue[400],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _EnvironmentMetric(
                    label: 'VOC',
                    value: gasTrend.toString(),
                    unit: 'rel',
                    icon: Icons.air,
                    iconColor: _getGasColor(gasTrend),
                  ),
                ),
                if (pressure != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: _EnvironmentMetric(
                      label: 'Pressure',
                      value: pressure!.toStringAsFixed(0),
                      unit: 'hPa',
                      icon: Icons.compress,
                      iconColor: Colors.purple[400],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color? _getGasColor(int gasTrend) {
    if (gasTrend < 150) return Colors.green[400];
    if (gasTrend < 250) return Colors.yellow[400];
    return Colors.red[400];
  }
}

class _EnvironmentMetric extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color? iconColor;

  const _EnvironmentMetric({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: iconColor,
            size: 20,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 2),
              Text(
                unit,
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Compact horizontal version
class CompactEnvironmentCard extends StatelessWidget {
  final double temperature;
  final double humidity;
  final int gasTrend;

  const CompactEnvironmentCard({
    Key? key,
    required this.temperature,
    required this.humidity,
    required this.gasTrend,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.thermostat_outlined,
            color: Colors.orange[400],
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            '${temperature.toStringAsFixed(1)}°C',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 12),
          Icon(
            Icons.water_drop,
            color: Colors.blue[400],
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(
            '${humidity.toStringAsFixed(0)}%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 12),
          Icon(
            Icons.air,
            color: _getGasColor(gasTrend),
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(
            '$gasTrend',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Color? _getGasColor(int gasTrend) {
    if (gasTrend < 150) return Colors.green[400];
    if (gasTrend < 250) return Colors.yellow[400];
    return Colors.red[400];
  }
}

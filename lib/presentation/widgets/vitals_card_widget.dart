import 'package:flutter/material.dart';

class VitalsCardWidget extends StatelessWidget {
  final String title;
  final String value;
  final String? unit;
  final String? timestamp;
  final Trend trend;
  final Color? accentColor;
  final IconData? icon;

  const VitalsCardWidget({
    Key? key,
    required this.title,
    required this.value,
    this.unit,
    this.timestamp,
    this.trend = Trend.neutral,
    this.accentColor,
    this.icon,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final defaultAccentColor = accentColor ?? const Color(0xFF00B4D8);
    final cardColor = Theme.of(context).cardColor;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: defaultAccentColor.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: defaultAccentColor.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 20,
                  color: defaultAccentColor,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              _buildTrendIcon(),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (unit != null) ...[
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    unit!,
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (timestamp != null) ...[
            const SizedBox(height: 4),
            Text(
              timestamp!,
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTrendIcon() {
    IconData iconData;
    Color iconColor;

    switch (trend) {
      case Trend.up:
        iconData = Icons.arrow_upward;
        iconColor = const Color(0xFFE63946); // Red
        break;
      case Trend.down:
        iconData = Icons.arrow_downward;
        iconColor = const Color(0xFF00B4D8); // Teal
        break;
      case Trend.neutral:
        iconData = Icons.remove;
        iconColor = Colors.grey;
        break;
    }

    return Icon(
      iconData,
      size: 16,
      color: iconColor,
    );
  }
}

enum Trend { up, down, neutral }

// Compact version for horizontal scrolling
class CompactVitalsCard extends StatelessWidget {
  final String title;
  final String value;
  final String? unit;
  final Trend trend;
  final Color? accentColor;

  const CompactVitalsCard({
    Key? key,
    required this.title,
    required this.value,
    this.unit,
    this.trend = Trend.neutral,
    this.accentColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final defaultAccentColor = accentColor ?? const Color(0xFF00B4D8);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: defaultAccentColor.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (unit != null) ...[
                const SizedBox(width: 2),
                Text(
                  unit!,
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 10,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

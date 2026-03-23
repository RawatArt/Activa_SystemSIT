import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/dashboard_data.dart';
import '../../../core/theme/app_theme.dart';

/// Displays a single donut chart for one [CategoryProgress].
class ActivityDonutChart extends StatelessWidget {
  final CategoryProgress category;

  const ActivityDonutChart({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final pct = category.percentage;
    final remaining = 1.0 - pct;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 80,
          height: 80,
          child: PieChart(
            PieChartData(
              startDegreeOffset: -90,
              sectionsSpace: 2,
              centerSpaceRadius: 24,
              sections: [
                PieChartSectionData(
                  value: pct * 100,
                  color: AppTheme.primary,
                  radius: 14,
                  showTitle: false,
                ),
                PieChartSectionData(
                  value: remaining * 100,
                  color: Colors.grey.shade200,
                  radius: 14,
                  showTitle: false,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          category.name,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          '${category.completed.toStringAsFixed(0)}/${category.target.toStringAsFixed(0)} ชม.',
          style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}

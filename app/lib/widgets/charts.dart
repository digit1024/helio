import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../theme.dart';

class PowerAreaChart extends StatelessWidget {
  final List<FlSpot> spots;
  final double maxY;
  final double xInterval;
  final String Function(double x)? bottomLabel;
  const PowerAreaChart({
    super.key,
    required this.spots,
    required this.maxY,
    this.xInterval = 6,
    this.bottomLabel,
  });

  @override
  Widget build(BuildContext context) {
    final top = maxY <= 0 ? 1000.0 : maxY * 1.15;
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: top,
        clipData: const FlClipData.all(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: top / 4,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: HelioColors.grid, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (v, _) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  _fmt(v),
                  style: HelioText.ui(
                    size: 11,
                    color: HelioColors.textTertiary,
                  ),
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: xInterval,
              getTitlesWidget: (v, _) => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  bottomLabel?.call(v) ?? v.toStringAsFixed(0),
                  style: HelioText.ui(
                    size: 11,
                    color: HelioColors.textTertiary,
                  ),
                ),
              ),
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.35,
            preventCurveOverShooting: true,
            barWidth: 3,
            gradient: const LinearGradient(
              colors: [HelioColors.accent, HelioColors.accentDeep],
            ),
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  HelioColors.accent.withValues(alpha: 0.28),
                  HelioColors.accent.withValues(alpha: 0.02),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _fmt(double w) {
    if (w >= 1000) return '${(w / 1000).toStringAsFixed(w >= 10000 ? 0 : 1)}k';
    return w.toStringAsFixed(0);
  }
}

class EnergyBars extends StatelessWidget {
  final List<BarEntry> bars;
  const EnergyBars({super.key, required this.bars});

  @override
  Widget build(BuildContext context) {
    final maxV = bars.fold<double>(0, (m, b) => b.value > m ? b.value : m);
    final top = maxV <= 0 ? 1.0 : maxV * 1.2;
    final interval = bars.length > 16 ? 5.0 : (bars.length > 8 ? 2.0 : 1.0);
    return BarChart(
      BarChartData(
        maxY: top,
        alignment: BarChartAlignment.spaceBetween,
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: top / 4,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: HelioColors.grid, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(touchTooltipData: BarTouchTooltipData()),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              getTitlesWidget: (v, _) => Text(
                PowerAreaChart._fmt(v),
                style: HelioText.ui(size: 11, color: HelioColors.textTertiary),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: interval,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= bars.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    bars[i].label,
                    style: HelioText.ui(
                      size: 10,
                      color: HelioColors.textTertiary,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < bars.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: bars[i].value,
                  width: bars.length > 20 ? 8 : 14,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  gradient: bars[i].highlight
                      ? const LinearGradient(
                          colors: [HelioColors.accentDeep, HelioColors.accent],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        )
                      : LinearGradient(
                          colors: [
                            HelioColors.accent.withValues(alpha: 0.55),
                            HelioColors.accent,
                          ],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class BarEntry {
  final String label;
  final double value;
  final bool highlight;
  const BarEntry(this.label, this.value, {this.highlight = false});
}

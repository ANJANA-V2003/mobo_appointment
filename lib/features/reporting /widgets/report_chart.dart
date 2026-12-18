import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/appointment_report_model.dart';
import 'report_preset.dart';

class ReportChart extends StatelessWidget {
  final ReportPreset preset;
  final List<AppointmentReportModel> reports;

  const ReportChart({super.key, required this.preset, required this.reports});

  static const Color primaryColor = Color(0xFFC03355);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (reports.isEmpty) {
      return _emptyState(isDark);
    }

    switch (preset) {
      case ReportPreset.appointmentType:
      case ReportPreset.staffComparison:
        return _buildBarChart(isDark);

      case ReportPreset.noShowTrend:
        return _buildNoShowChart(isDark);
    }
  }

  Widget _emptyState(bool isDark) {
    return Container(
      height: 180,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: isDark ? const Color(0xFF242424) : Colors.white,
      ),
      child: Text(
        'No report data available for this period',
        style: TextStyle(
          color: isDark ? Colors.white60 : Colors.grey,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildBarChart(bool isDark) {
    final chartReports = reports.take(8).toList();

    return Container(
      height: 280,
      padding: const EdgeInsets.fromLTRB(12, 20, 20, 12),
      decoration: _decoration(isDark),
      child: BarChart(
        BarChartData(
          maxY: _maxY(
            chartReports.map((e) => e.bookingCount.toDouble()).toList(),
          ),
          alignment: BarChartAlignment.spaceAround,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(
              color: isDark ? Colors.white12 : Colors.grey.shade200,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    fontSize: 10,
                    color: isDark ? Colors.white60 : Colors.grey,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();

                  if (index < 0 || index >= chartReports.length) {
                    return const SizedBox.shrink();
                  }

                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: SizedBox(
                      width: 55,
                      child: Text(
                        chartReports[index].groupName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9,
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => const Color(0xFF333333),
              tooltipBorderRadius: BorderRadius.circular(8),
              tooltipPadding: const EdgeInsets.all(8),
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  '${rod.toY.toInt()} bookings',
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                );
              },
            ),
          ),
          barGroups: List.generate(chartReports.length, (index) {
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: chartReports[index].bookingCount.toDouble(),
                  width: 20,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(5),
                  ),
                  color: primaryColor,
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildNoShowChart(bool isDark) {
    final chartReports = [...reports]
      ..sort((a, b) {
        final aDate = a.periodDate ?? DateTime(2000);
        final bDate = b.periodDate ?? DateTime(2000);
        return aDate.compareTo(bDate);
      });

    final maxBookings = _maxY(
      chartReports.map((e) => e.bookingCount.toDouble()).toList(),
    );

    return Container(
      height: 280,
      padding: const EdgeInsets.fromLTRB(12, 20, 20, 12),
      decoration: _decoration(isDark),
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxBookings,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: isDark ? Colors.white12 : Colors.grey.shade200),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    fontSize: 10,
                    color: isDark ? Colors.white60 : Colors.grey,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: chartReports.length > 7
                    ? (chartReports.length / 6).ceilToDouble()
                    : 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();

                  if (index < 0 || index >= chartReports.length) {
                    return const SizedBox.shrink();
                  }

                  final date = chartReports[index].periodDate;

                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      date == null ? '' : '${date.day}/${date.month}',
                      style: TextStyle(
                        fontSize: 9,
                        color: isDark ? Colors.white70 : Colors.black54,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            enabled: true,
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => const Color(0xFF333333),
              tooltipBorderRadius: BorderRadius.circular(8),
              tooltipPadding: const EdgeInsets.all(8),
              getTooltipItems: (spots) {
                return spots.map((spot) {
                  return LineTooltipItem(
                    '${spot.y.toInt()} no-shows',
                    const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                }).toList();
              },
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(
                chartReports.length,
                (index) => FlSpot(
                  index.toDouble(),
                  chartReports[index].noShowCount.toDouble(),
                ),
              ),
              isCurved: true,
              color: primaryColor,
              barWidth: 2,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) {
                  return FlDotCirclePainter(
                    radius: 3,
                    color: primaryColor,
                    strokeWidth: 1,
                    strokeColor: Colors.white,
                  );
                },
              ),
              belowBarData: BarAreaData(
                show: true,
                color: primaryColor.withValues(alpha: 0.10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _maxY(List<double> values) {
    if (values.isEmpty) return 5;

    final maxValue = values.reduce((a, b) => a > b ? a : b);
    return maxValue == 0 ? 5 : maxValue * 1.25;
  }

  BoxDecoration _decoration(bool isDark) {
    return BoxDecoration(
      color: isDark ? const Color(0xFF242424) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade200),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import '../models/appointment_report_model.dart';

class ReportSummaryCard extends StatelessWidget {
  final AppointmentReportSummary summary;

  const ReportSummaryCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: [
        _SummaryItem(
          title: 'Total Bookings',
          value: '${summary.totalBookings}',
          icon: HugeIcons.strokeRoundedCalendarUser,
          color: AppTheme.primaryColor,
          subtitle: 'Total Scheduled',
        ),
        _SummaryItem(
          title: 'Total Duration',
          value: '${summary.totalDurationHours.toStringAsFixed(1)} hrs',
          icon: HugeIcons.strokeRoundedClock01,
          color: AppTheme.primaryColor,
          subtitle: 'Total booked time',
        ),
        _SummaryItem(
          title: 'No Shows',
          value: '${summary.totalNoShows}',
          icon: HugeIcons.strokeRoundedUserBlock01,
          color: AppTheme.primaryColor,
          subtitle: 'Missed appointments',
        ),
        _SummaryItem(
          title: 'No-show Rate',
          value: '${summary.noShowRate.toStringAsFixed(1)}%',
          icon: HugeIcons.strokeRoundedAnalyticsDown,
          color: AppTheme.primaryColor,
          subtitle: 'Of total bookings',
        ),
      ],
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String title;
  final String subtitle;
  final String value;
  final List<List>? icon;
  final Color color;

  const _SummaryItem({
    required this.title,
    required this.value,
    this.icon,
    required this.color,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF242424) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : AppTheme.primaryColor,
                ),
              ),
              // HugeIcon(icon: icon!,color: color,strokeWidth: 1.5,size: 22,),
            ],
          ),

          SizedBox(height: 8),

          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white70 : Colors.grey.shade600,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 3),

          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              color: isDark ? Colors.white70 : Colors.grey.shade400,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

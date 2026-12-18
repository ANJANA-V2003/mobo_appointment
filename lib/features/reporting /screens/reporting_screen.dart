import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:mobo_appointment_project/core/routing/app_routes.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointments/providers/appointment_booking_provider.dart';
import 'package:mobo_appointment_project/features/login/provider/auth_provider.dart';
import 'package:mobo_appointment_project/features/reporting%20/screens/report_details_screen.dart';
import 'package:provider/provider.dart';

import '../providers/reporting_provider.dart';
import '../widgets/report_summary_card.dart';
import '../widgets/report_filter.dart';
import '../widgets/report_preset.dart';
import '../widgets/report_chart.dart';

class ReportingScreen extends StatefulWidget {
  const ReportingScreen({super.key});

  @override
  State<ReportingScreen> createState() => _ReportingScreenState();
}

class _ReportingScreenState extends State<ReportingScreen> {
  ReportPreset _selectedPreset = ReportPreset.appointmentType;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadReports();
    });
  }

  Future<void> _loadReports({DateTime? startDate, DateTime? endDate}) async {
    final authProvider = context.read<AuthProvider>();
    final reportingProvider = context.read<ReportingProvider>();

    final now = DateTime.now();

    await reportingProvider.loadReports(
      client: authProvider.client!,
      startDate: startDate ?? DateTime(now.year, now.month, 1),
      endDate: endDate ?? now,
    );
  }

  void _onDateRangeChanged(DateTimeRange range) {
    _loadReports(startDate: range.start, endDate: range.end);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportingProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        forceMaterialTransparency: true,
        title: Padding(
          padding: const EdgeInsets.only(left: 10),
          child: const Text(
            'Reports',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        centerTitle: false,
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadReports(
          startDate: provider.startDate,
          endDate: provider.endDate,
        ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ReportFilter(
                startDate: provider.startDate,
                endDate: provider.endDate,
                onDateRangeChanged: _onDateRangeChanged,
              ),

              const SizedBox(height: 20),

              _sectionTitle('Overview'),

              const SizedBox(height: 12),

              (provider.isLoading && provider.summary == null)
                  ? Center(
                      child: LoadingAnimationWidget.staggeredDotsWave(
                        color: Color(0xFFC03355),
                        size: 50,
                      ),
                    )
                  : (provider.summary != null)
                  ? ReportSummaryCard(summary: provider.summary!)
                  : _emptyMessage('No summary data available'),

              const SizedBox(height: 24),

              _sectionTitle('Detailed Reports'),

              const SizedBox(height: 12),

              ReportPresetSelector(
                selectedPreset: _selectedPreset,
                onChanged: (preset) {
                  setState(() {
                    _selectedPreset = preset;
                  });
                },
              ),

              const SizedBox(height: 16),

              if (provider.isLoading)
                 Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child:LoadingAnimationWidget.staggeredDotsWave(
                      color: Color(0xFFC03355),
                      size: 50,
                    ),
                  ),
                )
              else if (provider.errorMessage != null)
                _errorMessage(provider.errorMessage!)
              else
                _buildSelectedReport(provider, isDark),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedReport(ReportingProvider provider, bool isDark) {
    List reports;

    String title;

    switch (_selectedPreset) {
      case ReportPreset.appointmentType:
        reports = provider.typeReports;
        title = 'Bookings by Appointment Type';
        break;

      case ReportPreset.staffComparison:
        reports = provider.staffReports;
        title = 'Staff Comparison';
        break;

      case ReportPreset.noShowTrend:
        reports = provider.noShowTrend;
        title = 'No-show Trend';
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReportChart(preset: _selectedPreset, reports: reports.cast()),
        const SizedBox(height: 12),
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        _buildReportDetails(
          reports.cast(),
          isDark,
          _selectedPreset == ReportPreset.appointmentType
              ? 'appointment_type_id'
              : 'user_id',
        ),
      ],
    );
  }

  // Widget _buildReportDetails(List reports, bool isDark) {
  //   if (reports.isEmpty) {
  //     return _emptyMessage('No data available for this report');
  //   }
  //
  //   return Container(
  //     decoration: BoxDecoration(
  //       color: isDark ? const Color(0xFF242424) : Colors.white,
  //       borderRadius: BorderRadius.circular(14),
  //       border: Border.all(
  //         color: isDark ? Colors.white12 : Colors.grey.shade200,
  //       ),
  //     ),
  //     child: Column(
  //       children: reports.map<Widget>((report) {
  //         return ListTile(
  //           title: Text(
  //             report.groupName,
  //             style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
  //           ),
  //           subtitle: Text(
  //             '${report.noShowCount} no-shows',
  //             style: const TextStyle(
  //               fontSize: 11,
  //               fontWeight: FontWeight.w600,
  //               color: Colors.grey,
  //             ),
  //           ),
  //           trailing: Text(
  //             '${report.bookingCount} bookings',
  //             style: const TextStyle(
  //               fontSize: 12,
  //               fontWeight: FontWeight.w600,
  //               color: AppTheme.primaryColor,
  //             ),
  //           ),
  //         );
  //       }).toList(),
  //     ),
  //   );
  // }

  Widget _buildReportDetails(List reports, bool isDark, String groupField) {
    if (reports.isEmpty) {
      return _emptyMessage('No data available for this report');
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF242424) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.grey.shade200,
        ),
      ),
      child: Column(
        children: reports.map<Widget>((report) {
          return Material(
            color: Colors.transparent,
            child: ListTile(
              title: Text(
                report.groupName,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                '${report.noShowCount} no-shows',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${report.bookingCount} bookings',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
                ],
              ),
              onTap: () async {
                final reportingProvider = context.read<ReportingProvider>();
                final appointmentProvider = context
                    .read<AppointmentBookingProvider>();

                final selectedBookings = reportingProvider.getBookingsForGroup(
                  field: groupField,
                  groupId: report.groupId,
                );

                final eventIds = selectedBookings
                    .map((booking) => booking['id'])
                    .whereType<int>()
                    .toList();

                final client = context.read<AuthProvider>().client;
                if (client == null) return;

                final bookings = await appointmentProvider
                    .fetchBookingsByEventIds(
                      client: client,
                      eventIds: eventIds,
                    );

                if (!context.mounted) return;

                context.pushNamed(AppRoutes.reportDetails, extra: bookings);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
    );
  }

  Widget _emptyMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      child: Text(
        message,
        style: const TextStyle(fontSize: 13, color: Colors.grey),
      ),
    );
  }

  Widget _errorMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Colors.red, fontSize: 13),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:mobo_appointment_project/core/routing/app_routes.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_booking_model.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_filter_model.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/views/appointment_list_view.dart';

class ReportDetailsScreen extends StatelessWidget {
  final String title;
  final List<AppointmentBookingModel> bookings;

  const ReportDetailsScreen({
    super.key,
    required this.title,
    required this.bookings,
  });

  String _formatTime(DateTime? date) {
    if (date == null) return '';

    final hour = date.hour > 12
        ? date.hour - 12
        : date.hour == 0
        ? 12
        : date.hour;

    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyActions: false,
        forceMaterialTransparency: true,
        leading: IconButton(
          onPressed: () {
            context.pop();
          },
          icon: HugeIcon(
            icon: HugeIcons.strokeRoundedChevronLeft,
            strokeWidth: 2,
          ),
        ),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Padding(
          //   padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          //   child: Text(
          //     '${bookings.length} bookings',
          //     style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          //   ),
          // ),
          SizedBox(height: 10),
          Expanded(
            child: AppointmentListView(
              bookings: bookings,
              groupedBookings: {},
              groupNames: [],
              groupCounts: {},
              groupBy: AppointmentGroupBy.none,
              searchText: '',
              formatTime: _formatTime,
              onBookingTap: (booking) {
                context.pushNamed(
                  AppRoutes.bookingDetail,
                  extra: {'booking': booking, 'onStatusUpdated': null},
                );
              },
              shrinkWrap: false,
              isSelectionMode: false,
              selectedBookingIds: {},
              onBookingLongPress: (_) {},
              onBookingSelectionToggle: (_) {},
            ),
          ),
        ],
      ),
    );
  }
}

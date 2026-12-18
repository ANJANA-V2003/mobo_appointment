import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_booking_model.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_filter_model.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/appointment_card.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/appointment_day_header.dart';

class AppointmentListView extends StatelessWidget {
  final List<AppointmentBookingModel> bookings;
  final Map<String, List<AppointmentBookingModel>> groupedBookings;
  final List<String> groupNames;
  final Map<String, int> groupCounts;
  final AppointmentGroupBy groupBy;
  final ScrollController? scrollController;
  final String searchText;
  final String Function(DateTime?) formatTime;
  final Function(AppointmentBookingModel) onBookingTap;
  final bool shrinkWrap;

  // for the selection implementation
  final bool isSelectionMode;
  final Set<int> selectedBookingIds;
  final Function(int) onBookingLongPress;
  final Function(int) onBookingSelectionToggle;

  const AppointmentListView({
    super.key,
    required this.bookings,
    required this.groupedBookings,
    required this.groupNames,
    required this.groupCounts,
    required this.groupBy,
    this.scrollController,
    required this.searchText,
    required this.formatTime,
    required this.onBookingTap,
    this.shrinkWrap = false,
    this.isSelectionMode = false,
    this.selectedBookingIds = const {},
    required this.onBookingLongPress,
    required this.onBookingSelectionToggle,
  });

  @override
  Widget build(BuildContext context) {
// for the selectable items.

    Widget buildAppointmentItem(AppointmentBookingModel booking) {
      final isSelected = selectedBookingIds.contains(booking.id);

      return GestureDetector(
        onLongPress: () => onBookingLongPress(booking.id),
        child: AppointmentCard(
          clientName: booking.customerName,
          clientEmail: booking.customerEmail,
          clientPhone: booking.customerPhone,
          appointmentTime:
          '${formatTime(booking.startDateTime)} - '
              '${formatTime(booking.endDateTime)}',
          serviceName: booking.appointmentTypeName,
          status: booking.displayStatus,
          meetingLink: booking.videoLink,

          // Selection properties
          isSelectionMode: isSelectionMode,
          isSelected: isSelected,
          onSelectionToggle: () {
            onBookingSelectionToggle(booking.id);
          },

          // Normal appointment navigation
          onTap: () => onBookingTap(booking),
        ),
      );
    }

//     Widget buildAppointmentItem(AppointmentBookingModel booking) {
//       final isSelected = selectedBookingIds.contains(booking.id);
//
//       return GestureDetector(
//         onLongPress: () => onBookingLongPress(booking.id),
//         child: Row(
//           crossAxisAlignment: CrossAxisAlignment.center,
//           children: [
//             Expanded(
//               child: AppointmentCard(
//                 onTap: () {
//                   if (isSelectionMode) {
//                     onBookingSelectionToggle(booking.id);
//                   } else {
//                     onBookingTap(booking);
//                   }
//                 },
//                 clientName: booking.customerName,
//                 clientEmail: booking.customerEmail,
//                 clientPhone: booking.customerPhone,
//                 appointmentTime:
//                 '${formatTime(booking.startDateTime)} - '
//                     '${formatTime(booking.endDateTime)}',
//                 serviceName: booking.appointmentTypeName,
//                 status: booking.displayStatus,
//                 meetingLink: booking.videoLink,
//               ),
//             ),
//
//             if (isSelectionMode)
//             Padding(
//               padding: const EdgeInsets.all(4.0),
//               child: Checkbox(
//                 value: isSelected,
//                 onChanged: (_) => onBookingSelectionToggle(booking.id),
//                 visualDensity: VisualDensity.compact,
//                 materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
//               ),
//             ),
//           ],
//         ),
//       );
//     }

    if (bookings.isEmpty) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Lottie.asset(
                  'assets/lotties/empty ghost.json',
                  height: 280,
                  width: 280,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 15),
                Text(
                  searchText.isNotEmpty
                      ? 'No matching appointments found'
                      : 'No appointments found',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 15),
                Text(
                  searchText.isNotEmpty
                      ? 'There are no matching appointments to display.'
                      : 'There are no appointments to display.',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (groupBy == AppointmentGroupBy.none) {
      return SingleChildScrollView(
        controller: shrinkWrap ? null : scrollController,
        physics: shrinkWrap
            ? NeverScrollableScrollPhysics()
            : AlwaysScrollableScrollPhysics(),
        child: Column(
          children: bookings.map((booking) {
            return buildAppointmentItem(booking);
            //   AppointmentCard(
            //   onTap: () => onBookingTap(booking),
            //   clientName: booking.customerName,
            //   clientEmail: booking.customerEmail,
            //   clientPhone: booking.customerPhone,
            //   appointmentTime:
            //       '${formatTime(booking.startDateTime)} - '
            //       '${formatTime(booking.endDateTime)}',
            //   serviceName: booking.appointmentTypeName,
            //   status: booking.displayStatus,
            //   meetingLink: booking.videoLink,
            // );
          }).toList(),
        ),
      );
    }

    return SingleChildScrollView(
      controller: shrinkWrap ? null : scrollController,
      physics: shrinkWrap
          ? NeverScrollableScrollPhysics()
          : AlwaysScrollableScrollPhysics(),
      child: Column(
        children: [
          ...groupNames.map((groupName) {
            final groupItems = groupedBookings[groupName]!;

            final today = DateTime.now();

            final todayLabel =
                '${today.day.toString().padLeft(2, '0')}/'
                '${today.month.toString().padLeft(2, '0')}/'
                '${today.year}';

            final isToday =
                groupBy == AppointmentGroupBy.day && groupName == todayLabel;

            return Column(
              children: [
                AppointmentDayHeader(
                  title: isToday ? 'Today' : groupName,
                  appointmentSummary:
                      '${groupCounts[groupName] ?? groupItems.length} Appointments',
                  isToday: isToday,
                ),
                const SizedBox(height: 20),
                ...groupItems.map(
                  (booking) => buildAppointmentItem(booking)
                  //     AppointmentCard(
                  //   onTap: () => onBookingTap(booking),
                  //   clientName: booking.customerName,
                  //   clientEmail: booking.customerEmail,
                  //   clientPhone: booking.customerPhone,
                  //   appointmentTime:
                  //       '${formatTime(booking.startDateTime)} - '
                  //       '${formatTime(booking.endDateTime)}',
                  //   serviceName: booking.appointmentTypeName,
                  //   status: booking.displayStatus,
                  //   meetingLink: booking.videoLink,
                  // ),
                ),
                const SizedBox(height: 15),
              ],
            );
          }),
        ],
      ),
    );
  }
}

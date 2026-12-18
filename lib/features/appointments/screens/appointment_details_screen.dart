import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:hugeicons/hugeicons.dart';
import 'package:mobo_appointment_project/core/routing/app_routes.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_booking_model.dart';
import 'package:mobo_appointment_project/features/appointments/providers/appointment_booking_provider.dart';
import 'package:mobo_appointment_project/features/appointments/reschedule_appointment/services/appointment_reschedule_service.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/actions_drop_down_widget.dart';
import 'package:mobo_appointment_project/features/login/provider/auth_provider.dart';
import 'package:mobo_appointment_project/shared/widgets/snack_bar/custom_snack_bar.dart';
import 'package:odoo_rpc/odoo_rpc.dart';
import 'package:provider/provider.dart';

class AppointmentDetailsScreen extends StatefulWidget {
  const AppointmentDetailsScreen({
    super.key,
    required this.booking,
    this.onStatusUpdated,
  });
  final AppointmentBookingModel booking;
  final Future<void> Function()? onStatusUpdated;
  @override
  State<AppointmentDetailsScreen> createState() =>
      _AppointmentDetailsScreenState();
}

class _AppointmentDetailsScreenState extends State<AppointmentDetailsScreen> {
  String selectedTab = 'Contact';
  bool isUpdatingStatus = false;

  bool get isCheckInDone {
    return currentBooking.status == 'attended';
  }

  bool get isNoShowDone {
    return currentBooking.status == 'no_show';
  }

  String parseHtmlString(String htmlString) {
    final document = html_parser.parse(htmlString);
    return document.body?.text.trim() ?? '';
  }

  final tabs = const ['Contact', 'Meeting', 'Attendees', 'Intake', 'Notes'];

  int _getCalendarEventId() {
    // Normal booking: get the calendar event ID from its booking line.
    if (widget.booking.bookingLines.isNotEmpty) {
      final eventRelation =
          widget.booking.bookingLines.first['calendar_event_id'];

      if (eventRelation is List && eventRelation.isNotEmpty) {
        return eventRelation[0] as int;
      }

      if (eventRelation is int) {
        return eventRelation;
      }
    }

    // Cancelled event without a booking line:
    // in your provider, booking.id is set to the calendar event ID.
    return widget.booking.id;
  }

  late AppointmentBookingModel currentBooking;

  @override
  void initState() {
    super.initState();
    currentBooking = widget.booking;
  }

  Future<void> _refreshBookingDetails() async {
    final authProvider = context.read<AuthProvider>();
    final appointmentProvider = context.read<AppointmentBookingProvider>();

    final client = authProvider.client;
    if (client == null) return;

    try {
      final eventId = currentBooking.calendarEventId;
      final appointmentDate = currentBooking.startDateTime;

      if (appointmentDate == null) return;
      await appointmentProvider.fetchBookings(
        client: client,
        startDate: DateTime(appointmentDate.year, appointmentDate.month, 1),
        endDate: DateTime(appointmentDate.year, appointmentDate.month + 1, 1),
        staffId: authProvider.userId,
        isManager: true, // temporary ...
        fetchAll: true,
      );

      if (!mounted) return;

      final updatedBooking = appointmentProvider.bookings.where(
        (booking) => booking.calendarEventId == eventId,
      );

      if (updatedBooking.isNotEmpty) {
        setState(() {
          currentBooking = updatedBooking.first;
        });
      }
    } catch (e) {
      debugPrint('Failed to refresh booking details: $e');
    }
  }

  Future<void> _updateBookingStatus(String status) async {
    if (isUpdatingStatus) return;

    final authProvider = context.read<AuthProvider>();
    final OdooClient? client = authProvider.client;

    if (client == null) {
      CustomSnackbar.showServerUnreachable(context);
      return;
    }

    final eventId = _getCalendarEventId();

    setState(() {
      isUpdatingStatus = true;
    });

    try {
      await client.callKw({
        'model': 'calendar.event',
        'method': 'write',
        'args': [
          [eventId],
          {'appointment_status': status},
        ],
        'kwargs': {},
      });

      await _refreshBookingDetails();
      await widget.onStatusUpdated?.call();

      if (!mounted) return;

      CustomSnackbar.showSuccess(
        context,
        'Booking status updated successfully',
      );
    } catch (e) {
      if (!mounted) return;

      CustomSnackbar.showError(context, 'Failed to update booking: $e');
    } finally {
      if (mounted) {
        setState(() {
          isUpdatingStatus = false;
        });
      }
    }
  }

  Future<void> testAvailability() async {
    final client = context.read<AuthProvider>().client;

    if (client == null) return;

    final service = AppointmentRescheduleService();

    try {
      final result = await service.fetchAvailabilityData(
        client: client,
        appointmentTypeId: currentBooking.appointmentTypeId!,
        askedMonth: '2026-12',
        timezone: context.read<AuthProvider>().userTimezone,
        staffUserId: currentBooking.staffId,
      );

      final months = result['slots'] as List? ?? [];

      for (final month in months) {
        debugPrint('MONTH: ${month['month']}');

        final weeks = month['weeks'] as List? ?? [];

        for (final week in weeks) {
          for (final day in week) {
            final availableSlots = day['slots'] as List? ?? [];

            if (availableSlots.isNotEmpty) {
              debugPrint('DATE: ${day['day']}');
              debugPrint('AVAILABLE SLOTS: $availableSlots');
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Availability test failed: $e');
    }
  }

  Future<void> _showCancelDialog(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (dialogContext) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          constraints: BoxConstraints(minWidth: 320),
          backgroundColor: isDark ? Colors.grey[900] : Colors.white,
          title: const Text('Confirm Cancel'),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'This appointment will be cancelled.\n'
                'You can change the status later.',
              ),
            ],
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(
                        side: BorderSide(
                          color: AppTheme.primaryColor,
                          width: 2,
                        ),
                        borderRadius: BorderRadiusGeometry.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text(
                      'Keep',
                      style: TextStyle(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadiusGeometry.circular(12),
                      ),
                    ),
                    onPressed: () {
                      _updateBookingStatus('cancelled');
                      context.pop();
                    },
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: HugeIcon(
            icon: HugeIcons.strokeRoundedChevronLeft,
            strokeWidth: 2,
          ),
        ),
        title: const Text(
          'Booking Details',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          // Chatter navigation
          IconButton(
            onPressed: () {
              final eventId = _getCalendarEventId();

              context.pushNamed(AppRoutes.message, extra: eventId);
            },
            icon: HugeIcon(
              size: 24,
              icon: HugeIcons.strokeRoundedMessageMultiple01,
              color: Colors.grey.shade500,
            ),
          ),

          // Edit button
          IconButton(
            onPressed: () async {
              final updated = await context.pushNamed<bool>(
                AppRoutes.editDetails,
                extra: currentBooking,
              );

              if (updated == true && mounted) {
                await _refreshBookingDetails();
              }
            },
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedPencilEdit02,
              color: Colors.grey.shade500,
            ),
          ),

          // Actions dropdown
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ActionsDropdown(
              isCheckInDisabled: isUpdatingStatus || isCheckInDone,

              isNoShowDisabled: isUpdatingStatus || isNoShowDone,
              onCheckIn: () {
                _updateBookingStatus('attended');
                debugPrint('Check In clicked');
              },
              onNoShow: () {
                _updateBookingStatus('no_show');
                debugPrint('No Show clicked');
              },
              onCancel: () {
                _showCancelDialog(context);
                debugPrint('Cancel clicked');
              },
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          _BookingSummaryCard(booking: currentBooking),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                context.pushNamed(AppRoutes.schedule, extra: currentBooking);
              },
              child: const Text(
                'Reschedule Appointment',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: AppTheme.primaryColor,
                side: const BorderSide(color: AppTheme.primaryColor),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Choice chips, like the reference image
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: tabs.map((tab) {
                final isSelected = selectedTab == tab;

                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: SizedBox(
                    width: 90,
                    child: ChoiceChip(
                      showCheckmark: false,
                      label: Text(tab),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() {
                          selectedTab = tab;
                        });
                      },
                      selectedColor: Colors.black,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : Colors.grey.shade700,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: isSelected
                              ? Colors.black
                              : Colors.grey.shade300,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),

          // Content changes based on selected chip
          _SectionCard(
            title: _tabTitle(selectedTab),
            child: _tabContent(selectedTab),
          ),
          const SizedBox(height: 18),
        ],
      ),
    );
  }

  String _tabTitle(String tab) {
    switch (tab) {
      case 'Contact':
        return 'Contact Information';
      case 'Meeting':
        return 'Meeting Information';
      case 'Attendees':
        return 'Attendees';
      case 'Intake':
        return 'Intake Questionnaire';
      case 'Notes':
        return 'Meeting Notes';
      default:
        return tab;
    }
  }

  Widget _tabContent(String tab) {
    switch (tab) {
      case 'Contact':
        return Column(
          children: [
            _InfoRow(label: 'Customer', trailing: currentBooking.customerName),
            _InfoRow(label: 'Email', trailing: currentBooking.customerEmail),
            _InfoRow(label: 'Phone', trailing: currentBooking.customerPhone),
          ],
        );

      case 'Meeting':
        return Column(
          children: [
            _InfoRow(
              label: 'Appointment',
              trailing: currentBooking.appointmentTypeName,
            ),
            _InfoRow(label: 'Staff', trailing: currentBooking.staffName),
            _InfoRow(label: 'Status', trailing: currentBooking.status),

            _InfoRow(
              label: 'Format',
              trailing: currentBooking.videoLink.isNotEmpty
                  ? 'Online'
                  : 'Not specified',
            ),
            _InfoRow(
              label: 'Video Link',
              // trailing:
              //     currentBooking.videoLink != "false" &&
              //         currentBooking.videoLink.isNotEmpty
              //     ? currentBooking.videoLink
              //     : 'Not available',
            ),
            Container(
              height: 40,
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      currentBooking.videoLink != false &&
                              currentBooking.videoLink.isNotEmpty
                          ? Expanded(
                              child: Text(
                                currentBooking.videoLink,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontWeight: FontWeight.w500),
                              ),
                            )
                          : Text(
                              "Not Available",
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 10),
          ],
        );

      case 'Attendees':
        final attendees = currentBooking.attendees;

        if (attendees.isEmpty) {
          return const Text('No attendees found.');
        }

        return Column(
          children: attendees.map((attendee) {
            final partner = attendee['partner_id'];

            final name = attendee['common_name']?.toString().isNotEmpty == true
                ? attendee['common_name'].toString()
                : attendee['display_name']?.toString() ??
                      (partner is List && partner.length > 1
                          ? partner[1].toString()
                          : 'Unknown attendee');

            final email = attendee['email']?.toString() ?? '';
            final state = attendee['state']?.toString() ?? '';

            return _InfoRow(
              label: name,
              trailing: state.isNotEmpty ? state : email,
            );
          }).toList(),
        );

      case 'Intake':
        final answers = currentBooking.intakeAnswers;

        if (answers.isEmpty) {
          return const Text('No intake answers available.');
        }

        return Column(
          children: answers.map((answer) {
            final question = answer['questionName']?.toString() ?? '';

            final selectedAnswer =
                answer['selectedAnswerName']?.toString() ?? '';

            final textAnswer = answer['textAnswer']?.toString() ?? '';

            final displayAnswer = textAnswer.isNotEmpty
                ? textAnswer
                : selectedAnswer.isNotEmpty
                ? selectedAnswer
                : 'No answer provided';

            return _QuestionRow(
              question: question.isNotEmpty ? question : 'Question',
              answer: displayAnswer,
            );
          }).toList(),
        );
      case 'Notes':
        final notes = parseHtmlString(currentBooking.notes);

        return Text(
          notes != "false" && notes.isNotEmpty
              ? notes
              : 'No meeting notes available.',
          style: const TextStyle(fontSize: 14, height: 1.5),
        );

      default:
        return const SizedBox.shrink();
    }
  }
}

class _BookingSummaryCard extends StatelessWidget {
  final AppointmentBookingModel booking;

  const _BookingSummaryCard({required this.booking});

  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return 'Not available';

    final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;

    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';

    final month = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ][dateTime.month - 1];

    return '$month ${dateTime.day} • $hour:$minute $period';
  }

  String _formatDateRange() {
    final start = booking.startDateTime;
    final end = booking.endDateTime;

    if (start == null) return 'Not available';

    final startText = _formatDateTime(start);

    if (end == null) return startText;

    final endHour = end.hour % 12 == 0 ? 12 : end.hour % 12;
    final endMinute = end.minute.toString().padLeft(2, '0');
    final endPeriod = end.hour >= 12 ? 'PM' : 'AM';

    return '$startText – $endHour:$endMinute $endPeriod';
  }

  String _formatStatus(String status) {
    switch (status) {
      case 'request':
        return 'Request';
      case 'booked':
        return 'Booked';
      case 'attended':
        return 'Checked-In';
      case 'no_show':
        return 'No Show';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Not available';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.appointmentTypeName.isNotEmpty
                      ? booking.appointmentTypeName
                      : 'Appointment',
                  style: const TextStyle(
                    color: Color(0xFFB8325B),
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      booking.customerName.isNotEmpty
                          ? booking.customerName
                          : 'No customer',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),
                Row(
                  children: [
                    const HugeIcon(
                      icon: HugeIcons.strokeRoundedMail01,
                      size: 17,
                      strokeWidth: 2,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        booking.customerEmail.isNotEmpty
                            ? booking.customerEmail
                            : 'No email available',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey.shade300),
          Padding(
            padding: const EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: 5,
            ),
            child: Column(
              children: [
                _InfoRow(
                  label: 'Status',
                  trailing: _formatStatus(booking.status),
                ),
                _InfoRow(
                  label: 'Appointment Type',
                  trailing: booking.appointmentTypeName,
                ),
                _InfoRow(label: 'Date & Time', trailing: _formatDateRange()),
                _InfoRow(label: 'Staff', trailing: booking.staffName),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  // final String? subtitle;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      // padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 18,
                    ),
                  ),
                ),
                // if (subtitle != null)
                //   Text(
                //     subtitle!,
                //     style: const TextStyle( color: Colors.grey),
                //   ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey.shade300),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(
              left: 16,
              right: 16,
              top: 12,
              bottom: 5,
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String? trailing;

  const _InfoRow({required this.label, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600),
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }
}

class _QuestionRow extends StatelessWidget {
  final String question;
  final String answer;

  const _QuestionRow({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question,
            style: const TextStyle(fontSize: 10, color: Colors.grey),
          ),
          const SizedBox(height: 6),
          Text(answer),
        ],
      ),
    );
  }
}

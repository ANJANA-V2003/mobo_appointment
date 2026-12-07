import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_booking_model.dart';
import 'package:mobo_appointment_project/features/appointments/reschedule_appointment/models/availability_slot_model.dart';
import 'package:mobo_appointment_project/features/appointments/reschedule_appointment/providers/appointment_reschedule_provider.dart';
import 'package:mobo_appointment_project/features/login/provider/auth_provider.dart';
import 'package:mobo_appointment_project/shared/widgets/snack_bar/custom_snack_bar.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

class AppointmentRescheduleScreen extends StatefulWidget {
  AppointmentRescheduleScreen({super.key, required this.booking});
  final AppointmentBookingModel booking;

  @override
  State<AppointmentRescheduleScreen> createState() =>
      _AppointmentRescheduleScreenState();
}

class _AppointmentRescheduleScreenState
    extends State<AppointmentRescheduleScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMonth(currentMonth);
    });
  }

  Future<void> _loadMonth(DateTime month) async {
    final authProvider = context.read<AuthProvider>();
    final client = authProvider.client;

    if (client == null) {
      debugPrint('Odoo client is not available');
      return;
    }

    final appointmentTypeId = widget.booking.appointmentTypeId;

    if (appointmentTypeId == null) {
      debugPrint('Appointment type ID is missing');
      return;
    }

    final monthKey = DateFormat('yyyy-MM').format(month);

    await context.read<AppointmentRescheduleProvider>().loadMonth(
      client: client,
      appointmentTypeId: appointmentTypeId,
      month: monthKey,
      timezone: authProvider.userTimezone,
      staffUserId: null,
    );
  }

  //helper method for calendar event id
  int? _getCalendarEventId() {
    if (widget.booking.bookingLines.isEmpty) {
      return null;
    }

    final calendarEvent =
        widget.booking.bookingLines.first['calendar_event_id'];

    if (calendarEvent is List && calendarEvent.isNotEmpty) {
      return calendarEvent[0] as int;
    }

    return null;
  }

  Future<void> _confirmReschedule() async {
    final eventId = _getCalendarEventId();

    if (eventId == null || selectedSlotData == null || selectedStaff == null) {
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final rescheduleProvider = context.read<AppointmentRescheduleProvider>();

    try {
      await rescheduleProvider.rescheduleAppointment(
        client: authProvider.client!,
        eventId: eventId,
        start: selectedSlotData!.dateTime,
        stop: selectedSlotData!.dateTime.add(
          Duration(minutes: (selectedSlotData!.duration * 60).round()),
        ),
        staffId: selectedStaff!,
      );

      if (!mounted) return;

      CustomSnackbar.showSuccess(
        context,
        'Appointment rescheduled successfully',
      );

      context.pop();
    } catch (e) {
      if (!mounted) return;

      CustomSnackbar.showSuccess(context, 'Rescheduling failed: $e');

      debugPrint("ERROR==========$e");
    }
  }

  DateTime currentMonth = DateTime.now();
  DateTime? selectedDate;

  String? selectedSlot;
  AvailableSlotModel? selectedSlotData;

  int? selectedStaff;
  @override
  Widget build(BuildContext context) {
    final rescheduleProvider = context.watch<AppointmentRescheduleProvider>();

    final availableStaff = rescheduleProvider.staffForSelectedDate;

    final timeSlots = selectedStaff == null
        ? <AvailableSlotModel>[]
        : rescheduleProvider.selectedDateSlots
              .where((slot) => slot.staffUserId == selectedStaff)
              .toList();

    return RefreshIndicator(
      onRefresh: () => _loadMonth(currentMonth),
      child: Scaffold(
        appBar: AppBar(
          forceMaterialTransparency: true,
          leading: IconButton(
            onPressed: () => context.pop(),
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedChevronLeft,
              strokeWidth: 2,
            ),
          ),
          title: const Text(
            'Reschedule',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            scrollDirection: Axis.vertical,
            physics: AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TableCalendar(
                  calendarStyle: const CalendarStyle(
                    todayDecoration: BoxDecoration(
                      color: Color(0xFFEFD5DC),
                      shape: BoxShape.circle,
                    ),
                    todayTextStyle: TextStyle(color: Color(0xFFC03355)),
                    selectedDecoration: BoxDecoration(
                      color: Color(0xFFC03355),
                      shape: BoxShape.circle,
                    ),
                    selectedTextStyle: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    outsideDaysVisible: false,
                  ),
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2035, 12, 31),
                  focusedDay: currentMonth,
                  selectedDayPredicate: (day) {
                    return isSameDay(selectedDate, day);
                  },
                  onDaySelected: (selectedDay, focusedDay) {
                    setState(() {
                      selectedDate = selectedDay;
                      currentMonth = focusedDay;
                      selectedSlot = null;
                      selectedStaff = null;
                      selectedSlotData = null;
                    });

                    context.read<AppointmentRescheduleProvider>().selectDate(
                      selectedDay,
                    );
                  },
                  onPageChanged: (focusedDay) {
                    currentMonth = focusedDay;
                    _loadMonth(focusedDay);
                  },
                  calendarFormat: CalendarFormat.month,
                  headerStyle: const HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    titleTextStyle: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    leftChevronIcon: Icon(
                      Icons.chevron_left,
                      color: Color(0xFFC03355),
                    ),
                    rightChevronIcon: Icon(
                      Icons.chevron_right,
                      color: Color(0xFFC03355),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                if (selectedDate == null) ...[
                  const SizedBox(height: 20),
                  const Center(
                    child: Text(
                      'Please select a date to view available slots',
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 24),

                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Available  Staff',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: availableStaff.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 2.8,
                          mainAxisExtent: 50,
                        ),
                    itemBuilder: (context, index) {
                      final staff = availableStaff[index];
                      final staffId = staff['id'] as int;
                      final staffName = staff['name'].toString();
                      final isSelected = selectedStaff == staffId;

                      return InkWell(
                        onTap: () {
                          setState(() {
                            selectedStaff = staffId;
                            selectedSlot = null;
                            selectedSlotData = null;
                          });
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFFC03355)
                                  : Colors.grey.shade300,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            staffName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  if (selectedStaff == null) ...[
                    const SizedBox(height: 20),
                    const Center(
                      child: Text(
                        'Please select a staff member to view available time slots',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                    ),
                  ] else ...[
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Available Time Slots',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    if (timeSlots.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            'No available time slots for this staff member',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      )
                    else
                      // Keep your existing GridView.builder here.
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: timeSlots.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 2.2,
                              mainAxisExtent: 45,
                            ),
                        itemBuilder: (context, index) {
                          final slot = timeSlots[index].startHour;
                          final isSelected = selectedSlot == slot;

                          return InkWell(
                            onTap: () {
                              setState(() {
                                selectedSlot = slot;
                                selectedSlotData = timeSlots[index];
                              });
                              debugPrint('Selected Date: $selectedDate');
                              debugPrint('Selected Staff ID: $selectedStaff');
                              debugPrint(
                                'Selected Slot: ${selectedSlotData?.startHour}',
                              );
                              debugPrint(
                                'Selected Slot Staff ID: ${selectedSlotData?.staffUserId}',
                              );
                              debugPrint(
                                'Selected Slot DateTime: ${selectedSlotData?.dateTime}',
                              );
                              debugPrint(
                                'Selected Slot Duration: ${selectedSlotData?.duration}',
                              );
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.black : Colors.white,
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.black
                                      : Colors.grey.shade300,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                slot,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.black87,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed:
                          selectedDate != null &&
                              selectedSlot != null &&
                              selectedStaff != null &&
                              selectedSlotData != null
                          ? _confirmReschedule
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFC03355),
                        disabledBackgroundColor: Colors.grey.shade300,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Confirm Reschedule',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

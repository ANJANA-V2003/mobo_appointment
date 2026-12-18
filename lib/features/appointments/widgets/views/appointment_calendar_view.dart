import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_booking_model.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_filter_model.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/views/appointment_list_view.dart';

class AppointmentCalendarView extends StatefulWidget {
  final List<AppointmentBookingModel> bookings;
  final String Function(DateTime?) formatTime;
  final ValueChanged<AppointmentBookingModel> onBookingTap;
  final ValueChanged<DateTime> onMonthChanged;
  final int currentPage;
  final int pageSize;
  final ValueChanged<int> onSelectedDateChanged;
  final DateTime currentMonth;

  const AppointmentCalendarView({
    super.key,
    required this.bookings,
    required this.formatTime,
    required this.onBookingTap,
    required this.onMonthChanged,
    required this.currentPage,
    required this.pageSize,
    required this.onSelectedDateChanged,
    required this.currentMonth,
  });

  @override
  State<AppointmentCalendarView> createState() =>
      _AppointmentCalendarViewState();
}

class _AppointmentCalendarViewState extends State<AppointmentCalendarView> {
  late DateTime _currentMonth;
  DateTime? _selectedDate;

  final ScrollController _listScrollController = ScrollController();

  List<AppointmentBookingModel> get _selectedDateBookings {
    if (_selectedDate == null) {
      return [];
    }

    return widget.bookings.where((booking) {
      final bookingDate = booking.startDateTime;

      if (bookingDate == null) {
        return false;
      }

      return bookingDate.year == _selectedDate!.year &&
          bookingDate.month == _selectedDate!.month &&
          bookingDate.day == _selectedDate!.day;
    }).toList();
  }

  bool _hasAppointmentsOnDate(DateTime date) {
    return widget.bookings.any((booking) {
      // any check at-least one apt matches the current date.
      final bookingDate = booking.startDateTime;

      if (bookingDate == null) return false;

      return bookingDate.year == date.year &&
          bookingDate.month == date.month &&
          bookingDate.day == date.day;
    });
  }

  List<AppointmentBookingModel> get _visibleBookings {
    final startIndex = widget.currentPage * widget.pageSize;

    return _selectedDateBookings
        .skip(startIndex)
        .take(widget.pageSize)
        .toList();
  }

  @override
  void initState() {
    super.initState();

    // final today = DateTime.now();
    _currentMonth = DateTime(
      widget.currentMonth.year,
      widget.currentMonth.month,
    );
    // DateTime(today.year, today.month);
  }

  int get _daysInMonth {
    return DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
  }

  int get _firstWeekdayOfMonth {
    return DateTime(_currentMonth.year, _currentMonth.month, 1).weekday % 7;
    // return DateTime(_currentMonth.year, _currentMonth.month, 1).weekday;
  }

  void _goToPreviousMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
      _selectedDate = null;
    });

    widget.onMonthChanged(_currentMonth);
  }

  void _goToNextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
      _selectedDate = null;
    });

    widget.onMonthChanged(_currentMonth);
  }

  @override
  void dispose() {
    _listScrollController.dispose();
    super.dispose();
  }

  Widget _monthNavigation() {
    Widget arrowButton(IconData icon, VoidCallback onTap) {
      return Material(
        color: const Color(0xFFC03355),
        borderRadius: BorderRadius.circular(8),
        child: IconButton(
          onPressed: onTap,
          icon: Icon(icon, color: Colors.white),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          arrowButton(Icons.chevron_left, _goToPreviousMonth),

          const SizedBox(width: 10),

          Expanded(
            child: Material(
              color: const Color(0xFFC03355),
              borderRadius: BorderRadius.circular(8),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _showMonthYearPicker,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Center(
                    child: Text(
                      DateFormat('MMMM yyyy').format(_currentMonth),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 10),

          arrowButton(Icons.chevron_right, _goToNextMonth),
        ],
      ),
    );
  }

  Future<void> _showMonthYearPicker() async {
    int tempYear = _currentMonth.year;
    int tempMonth = _currentMonth.month;

    final months = List.generate(
      12,
      (index) => DateFormat('MMMM').format(DateTime(2026, index + 1)),
    );

    final years = List.generate(
      21,
      (index) => DateTime.now().year - 10 + index,
    );

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              constraints: BoxConstraints(),
              backgroundColor: Colors.white,
              alignment: Alignment.topCenter,
              // actionsPadding: EdgeInsets.only(top: 40),
              title: const Text(
                'Select Month & Year',
                style: TextStyle(fontSize: 20),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButton<int>(
                    value: tempMonth,
                    isExpanded: true,
                    items: List.generate(
                      12,
                      (index) => DropdownMenuItem(
                        value: index + 1,
                        child: Text(months[index]),
                      ),
                    ),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          tempMonth = value;
                        });
                      }
                    },
                  ),
                  DropdownButton<int>(
                    value: years.contains(tempYear) ? tempYear : null,
                    isExpanded: true,
                    hint: const Text('Select year'),
                    items: years.map((year) {
                      return DropdownMenuItem(
                        value: year,
                        child: Text(year.toString()),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          tempYear = value;
                        });
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _currentMonth = DateTime(tempYear, tempMonth);
                      _selectedDate = null;
                    });
                    Navigator.pop(dialogContext);
                    widget.onMonthChanged(_currentMonth);
                  },
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      physics: ScrollPhysics.alwaysScrollable(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(15),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _monthNavigation(),
                  //Weekday names
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    color: const Color(0xFFFCECEF),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children:
                          const [
                            'SUN',
                            'MON',
                            'TUE',
                            'WED',
                            'THU',
                            'FRI',
                            'SAT',
                          ].map((day) {
                            return Text(
                              day,
                              style: TextStyle(
                                color: Color(0xFFC03355),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            );
                          }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Calendar dates
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          childAspectRatio: 1,
                        ),
                    itemCount: _firstWeekdayOfMonth + _daysInMonth,
                    itemBuilder: (context, index) {
                      final dayNumber = index - _firstWeekdayOfMonth + 1;

                      if (dayNumber < 1) {
                        return const SizedBox();
                      }

                      final date = DateTime(
                        _currentMonth.year,
                        _currentMonth.month,
                        dayNumber,
                      );

                      final today = DateTime.now();

                      final isToday =
                          date.year == today.year &&
                          date.month == today.month &&
                          date.day == today.day;

                      final isSelected =
                          _selectedDate != null &&
                          date.year == _selectedDate!.year &&
                          date.month == _selectedDate!.month &&
                          date.day == _selectedDate!.day;

                      return InkWell(
                        onTap: () {
                          setState(() {
                            _selectedDate = date;
                          });
                          widget.onSelectedDateChanged(
                            _selectedDateBookings.length,
                          );
                        },
                        borderRadius: BorderRadius.circular(30),
                        child: Container(
                          margin: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: isToday
                                ? const Color(0xFFFBEEEE)
                                : Colors.transparent,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                    color: const Color(0xFFC03355),
                                    width: 2,
                                  )
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                dayNumber.toString(),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black,
                                ),
                              ),

                              const SizedBox(height: 3),

                              if (_hasAppointmentsOnDate(date))
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.primaryColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          _selectedDate == null
              ? Text(
                  "Tap a date to view appointments",
                  style: TextStyle(color: Colors.grey.shade400),
                )
              : Padding(
                  padding: const EdgeInsets.only(left: 15, right: 15),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedDate != null
                            ? DateFormat(
                                'MMM d, yyyy - EEEE',
                              ).format(_selectedDate!)
                            : DateFormat('MMMM yyyy').format(_currentMonth),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 18,
                        ),
                      ),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCECEF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_selectedDateBookings.length} Appointments',
                          style: const TextStyle(
                            color: Color(0xFFC03355),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

          const SizedBox(height: 5),

          if (_selectedDate != null)
            AppointmentListView(
              bookings: _visibleBookings,
              scrollController: _listScrollController,
              groupedBookings: {},
              groupNames: [],
              groupCounts: {},
              groupBy: AppointmentGroupBy.none,
              searchText: '',
              formatTime: widget.formatTime,
              onBookingTap: widget.onBookingTap,
              shrinkWrap: true,
              onBookingLongPress: (int p1) {},
              onBookingSelectionToggle: (int p1) {},
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/features/appointments/reschedule_appointment/models/availability_day_model.dart';
import 'package:mobo_appointment_project/features/appointments/reschedule_appointment/models/availability_slot_model.dart';
import 'package:mobo_appointment_project/features/appointments/reschedule_appointment/models/available_month_model.dart';
import 'package:odoo_rpc/odoo_rpc.dart';
import 'package:intl/intl.dart';
import '../services/appointment_reschedule_service.dart';

class AppointmentRescheduleProvider extends ChangeNotifier {
  final AppointmentRescheduleService _service = AppointmentRescheduleService();

  // Availability data
  List<AvailableMonthModel> availableMonths = [];

  // Loading state
  bool isLoading = false;

  // Error state
  String? errorMessage;
  DateTime? selectedDate;
  String? selectedMonth;

  Set<String> fetchedMonths = {};
  List<Map<String, dynamic>> availableStaff = [];

  void selectDate(DateTime date) {
    selectedDate = date;
    notifyListeners();
  }

  void selectMonth(String month) {
    selectedMonth = month;
    notifyListeners();
  }

  String _getMonthKey(String monthName) {
    final date = DateFormat('MMMM yyyy').parse(monthName);

    return DateFormat('yyyy-MM').format(date);
  }

  List<AvailableSlotModel> get selectedDateSlots {
    if (selectedDate == null) return [];

    return getSlotsForDate(selectedDate!);
  }

  AvailableMonthModel? getSelectedMonthData() {
    if (selectedMonth == null) return null;

    for (final month in availableMonths) {
      if (_getMonthKey(month.month) == selectedMonth) {
        return month;
      }
    }

    return null;
  }

  List<int> get availableStaffIds {
    final staffIds = <int>{};

    for (final month in availableMonths) {
      for (final week in month.weeks) {
        for (final day in week) {
          for (final slot in day.slots) {
            if (slot.staffUserId != null) {
              staffIds.add(slot.staffUserId!);
            }
          }
        }
      }
    }

    return staffIds.toList();
  }

  List<Map<String, dynamic>> get staffForSelectedDate {
    if (selectedDate == null) return [];

    final staffIds = <int>{};

    for (final month in availableMonths) {
      for (final week in month.weeks) {
        for (final day in week) {
          final isSameDate =
              day.date.year == selectedDate!.year &&
              day.date.month == selectedDate!.month &&
              day.date.day == selectedDate!.day;

          if (isSameDate) {
            for (final slot in day.slots) {
              if (slot.staffUserId != null) {
                staffIds.add(slot.staffUserId!);
              }
            }
          }
        }
      }
    }

    return availableStaff
        .where((staff) => staffIds.contains(staff['id']))
        .toList();
  }

  Future<void> fetchAvailability({
    required OdooClient client,
    required int appointmentTypeId,
    required String askedMonth,
    required String timezone,
    int? staffUserId,
    int? resourceSelectedId,
    int askedCapacity = 1,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await _service.fetchAvailabilityData(
        client: client,
        appointmentTypeId: appointmentTypeId,
        askedMonth: askedMonth,
        timezone: timezone,
        staffUserId: staffUserId,
        resourceSelectedId: resourceSelectedId,
        askedCapacity: askedCapacity,
      );

      final monthList = response['slots'] as List? ?? [];

      final fetchedData = monthList.map((month) {
        return AvailableMonthModel.fromJson(Map<String, dynamic>.from(month));
      }).toList();

      // Merge new months with existing months
      for (final newMonth in fetchedData) {
        final existingIndex = availableMonths.indexWhere(
          (month) => month.month == newMonth.month,
        );

        if (existingIndex != -1) {
          availableMonths[existingIndex] = newMonth;
        } else {
          availableMonths.add(newMonth);
        }
      }
    } catch (e) {
      errorMessage = e.toString();
      debugPrint('Availability Provider Error: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  List<AvailableSlotModel> getSlotsForDate(DateTime selectedDate) {
    // Find the matching month
    for (final month in availableMonths) {
      // Loop through each week
      for (final week in month.weeks) {
        // Loop through each day
        for (final day in week) {
          // Compare calendar dates
          if (day.date.year == selectedDate.year &&
              day.date.month == selectedDate.month &&
              day.date.day == selectedDate.day) {
            return day.slots;
          }
        }
      }
    }

    // No matching date found
    return [];
  }

  Future<void> loadMonth({
    required OdooClient client,
    required int appointmentTypeId,
    required String month,
    required String timezone,
    int? staffUserId,
    int? resourceSelectedId,
  }) async {
    selectedMonth = month;

    if (selectedDate != null) {
      final selectedDateMonth = DateFormat('yyyy-MM').format(selectedDate!);

      if (selectedDateMonth != month) {
        selectedDate = null;
      }
    }

    notifyListeners();

    if (fetchedMonths.contains(month)) {
      return;
    }

    // 1. Fetch combined availability to discover staff IDs.
    await fetchAvailability(
      client: client,
      appointmentTypeId: appointmentTypeId,
      askedMonth: month,
      timezone: timezone,
      staffUserId: null,
      resourceSelectedId: resourceSelectedId,
    );

    if (errorMessage != null) return;

    // 2. Fetch staff names using the discovered IDs.
    availableStaff = await _service.fetchAvailableStaff(
      client: client,
      staffIds: availableStaffIds,
    );

    // 3. Fetch availability separately for each staff member.
    final staffMonthResults = <List<AvailableMonthModel>>[];

    for (final staff in availableStaff) {
      final id = staff['id'] as int;

      final response = await _service.fetchAvailabilityData(
        client: client,
        appointmentTypeId: appointmentTypeId,
        askedMonth: month,
        timezone: timezone,
        staffUserId: id,
        resourceSelectedId: resourceSelectedId,
      );

      final monthList = response['slots'] as List? ?? [];

      final staffMonths = monthList.map((item) {
        return AvailableMonthModel.fromJson(Map<String, dynamic>.from(item));
      }).toList();

      staffMonthResults.add(staffMonths);
    }

    // 4. Combine all staff slots into the calendar.
    if (staffMonthResults.isNotEmpty) {
      final mergedMonths = _combineStaffMonths(staffMonthResults);

      for (final mergedMonth in mergedMonths) {
        final index = availableMonths.indexWhere(
          (existing) => existing.month == mergedMonth.month,
        );

        if (index != -1) {
          availableMonths[index] = mergedMonth;
        } else {
          availableMonths.add(mergedMonth);
        }
      }
    }

    fetchedMonths.add(month);
    notifyListeners();
  }

  List<AvailableMonthModel> _combineStaffMonths(
    List<List<AvailableMonthModel>> staffMonthResults,
  ) {
    if (staffMonthResults.isEmpty) return [];

    final baseMonths = staffMonthResults.first;

    return baseMonths.map((baseMonth) {
      final slotsByDate = <String, List<AvailableSlotModel>>{};

      // Collect slots from every staff member.
      for (final staffMonths in staffMonthResults) {
        for (final month in staffMonths) {
          for (final week in month.weeks) {
            for (final day in week) {
              final dateKey = DateFormat('yyyy-MM-dd').format(day.date);

              slotsByDate.putIfAbsent(dateKey, () => []);
              slotsByDate[dateKey]!.addAll(day.slots);
            }
          }
        }
      }

      // Rebuild the calendar using the combined slots.
      final mergedWeeks = baseMonth.weeks.map((week) {
        return week.map((day) {
          final dateKey = DateFormat('yyyy-MM-dd').format(day.date);

          return AvailableDayModel(
            date: day.date,
            dayNumber: day.dayNumber,
            slots: slotsByDate[dateKey] ?? [],
          );
        }).toList();
      }).toList();

      return AvailableMonthModel(
        id: baseMonth.id,
        month: baseMonth.month,
        weeks: mergedWeeks,
      );
    }).toList();
  }

  Future<void> rescheduleAppointment({
    required OdooClient client,
    required int eventId,
    required DateTime start,
    required DateTime stop,
    required int staffId,
  }) async {
    await _service.rescheduleAppointment(
      client: client,
      eventId: eventId,
      start: start,
      stop: stop,
      staffId: staffId,
    );
  }

  void debugSelectedDateSlots() {
    debugPrint('Selected date: $selectedDate');
    debugPrint('Available slots: ${selectedDateSlots.length}');

    for (final slot in selectedDateSlots) {
      debugPrint('Slot: ${slot.startHour}');
    }
  }
}

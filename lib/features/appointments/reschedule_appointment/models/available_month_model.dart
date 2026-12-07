
import 'package:mobo_appointment_project/features/appointments/reschedule_appointment/models/availability_day_model.dart';

class AvailableMonthModel {
  final int id;
  final String month;
  final List<List<AvailableDayModel>> weeks;

  AvailableMonthModel({
    required this.id,
    required this.month,
    required this.weeks,
  });

  factory AvailableMonthModel.fromJson(Map<String, dynamic> json) {
    final weekList = json['weeks'] as List? ?? [];

    return AvailableMonthModel(
      id: json['id'] as int,
      month: json['month']?.toString() ?? '',
      weeks: weekList.map((week) {
        return (week as List).map((day) {
          return AvailableDayModel.fromJson(
            Map<String, dynamic>.from(day),
          );
        }).toList();
      }).toList(),
    );
  }
}

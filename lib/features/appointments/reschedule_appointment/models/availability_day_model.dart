
import 'package:mobo_appointment_project/features/appointments/reschedule_appointment/models/availability_slot_model.dart';


class AvailableDayModel {
  final DateTime date;
  final int dayNumber;
  final List<AvailableSlotModel> slots;

  AvailableDayModel({
    required this.date,
    required this.dayNumber,
    required this.slots,
  });

  factory AvailableDayModel.fromJson(Map<String, dynamic> json) {
    final slotList = json['slots'] as List? ?? [];

    return AvailableDayModel(
      date: DateTime.parse(json['day'].toString()),
      dayNumber: json['day_number'] as int,
      slots: slotList.map((slot) {
        return AvailableSlotModel.fromJson(
          Map<String, dynamic>.from(slot),
        );
      }).toList(),
    );
  }
}

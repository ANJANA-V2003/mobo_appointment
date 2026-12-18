
import 'package:flutter/material.dart';
import 'edit_booking_picker_field.dart';
import 'edit_booking_section.dart';

class EditBookingScheduleSection extends StatelessWidget {
  final String startDate;
  final String endDate;
  final String startTime;
  final String endTime;

  final VoidCallback onStartDateTap;
  final VoidCallback onEndDateTap;
  final VoidCallback onStartTimeTap;
  final VoidCallback onEndTimeTap;

  const EditBookingScheduleSection({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.startTime,
    required this.endTime,
    required this.onStartDateTap,
    required this.onEndDateTap,
    required this.onStartTimeTap,
    required this.onEndTimeTap,
  });

  @override
  Widget build(BuildContext context) {
    return EditBookingSection(
      title: 'Schedule',
      children: [
        Row(
          children: [
            Expanded(
              child: EditBookingPickerField(
                label: 'Start Date',
                hint: 'Select start date',
                value: startDate,
                onTap: onStartDateTap,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: EditBookingPickerField(
                label: 'End Date',
                hint: 'Select end date',
                value: endDate,
                onTap: onEndDateTap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(
              child: EditBookingPickerField(
                label: 'Start Time',
                hint: 'Select start time',
                value: startTime,
                onTap: onStartTimeTap,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: EditBookingPickerField(
                label: 'End Time',
                hint: 'Select end time',
                value: endTime,
                onTap: onEndTimeTap,
              ),
            ),
          ],
        ),
      ],
    );
  }
}


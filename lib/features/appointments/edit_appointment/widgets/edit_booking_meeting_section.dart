
import 'package:flutter/material.dart';

import 'edit_booking_section.dart';
import 'edit_booking_text_field.dart';

class EditBookingMeetingSection extends StatelessWidget {
  final TextEditingController meetingLinkController;
  final TextEditingController notesController;

  const EditBookingMeetingSection({
    super.key,
    required this.meetingLinkController,
    required this.notesController,
  });

  @override
  Widget build(BuildContext context) {
    return EditBookingSection(
      title: 'Meeting',
      children: [
        EditBookingTextField(
          label: 'Meeting Link',
          controller: meetingLinkController,
          hint: 'Enter meeting link',
        ),
        const SizedBox(height: 16),
        EditBookingTextField(
          label: 'Meeting Notes',
          controller: notesController,
          hint: 'Enter meeting notes',
          maxLines: 4,
        ),
      ],
    );
  }
}

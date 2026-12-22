import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/features/booking/widgets/booking_text_fields.dart';

class AppointmentFormField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool required;

  const AppointmentFormField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.required = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
              children: [
                TextSpan(text: label),
                if (required)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(color: Colors.red),
                  ),
              ],
            ),
          ),
        ),
        BookingTextField(
          controller: controller,
          hintText: hint,
          readOnly: false,
        ),
      ],
    );
  }
}

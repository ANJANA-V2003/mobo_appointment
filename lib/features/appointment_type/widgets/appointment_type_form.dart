import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointment_type/models/unique_slot_model.dart';
import 'package:mobo_appointment_project/features/appointment_type/widgets/appointment_form_field.dart';
import 'package:mobo_appointment_project/features/appointment_type/widgets/appointment_form_dropdown.dart';
import 'package:mobo_appointment_project/features/appointment_type/widgets/appointment_section_title.dart';
import 'package:mobo_appointment_project/features/appointment_type/widgets/calendar_slot_editor.dart';
import 'package:mobo_appointment_project/features/appointment_type/widgets/non_repeating_slot_editor.dart';

class AppointmentTypeForm extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController durationController;
  final TextEditingController minScheduleController;
  final TextEditingController minCancellationController;
  final TextEditingController maxScheduleDaysController;
  final TextEditingController confirmationController;

  final String? timezone;
  final Map<String, String> timezones;
  final bool isLoadingTimezones;
  final String scheduleBasedOn;
  final String assignmentMethod;
  final String slotScheduling;

  final bool allowGuests;
  final bool autoConfirm;
  final bool isPublished;

  final ValueChanged<String> onTimezoneChanged;
  final ValueChanged<String> onScheduleBasedOnChanged;
  final ValueChanged<String> onAssignmentMethodChanged;
  final ValueChanged<String> onSlotSchedulingChanged;

  final ValueChanged<bool> onAllowGuestsChanged;
  final ValueChanged<bool> onAutoConfirmChanged;
  final ValueChanged<bool> onPublishedChanged;

  final ValueChanged<List<UniqueSlotModel>> onSlotsChanged;
  final int selectedSlotCount;

  final Widget memberSelector;

  const AppointmentTypeForm({
    super.key,
    required this.nameController,
    required this.durationController,
    required this.minScheduleController,
    required this.minCancellationController,
    required this.maxScheduleDaysController,
    required this.confirmationController,
    required this.timezone,
    required this.timezones,
    required this.isLoadingTimezones,
    required this.scheduleBasedOn,
    required this.assignmentMethod,
    required this.slotScheduling,
    required this.allowGuests,
    required this.autoConfirm,
    required this.isPublished,
    required this.onTimezoneChanged,
    required this.onScheduleBasedOnChanged,
    required this.onAssignmentMethodChanged,
    required this.onSlotSchedulingChanged,
    required this.onAllowGuestsChanged,
    required this.onAutoConfirmChanged,
    required this.onPublishedChanged,
    required this.onSlotsChanged,
    required this.selectedSlotCount,
    required this.memberSelector,
  });

  void _showCustomSlotsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          child: SizedBox(
            width: 700,
            height: 680,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Custom Available Slots',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const Text(
                    'Select dates and times when this appointment '
                        'can be booked.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: NonRepeatingSlotEditor(
                      onChanged: onSlotsChanged,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () =>
                          Navigator.pop(dialogContext),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppointmentSectionTitle(title: 'Basic Information'),

        AppointmentFormField(
          label: 'Appointment Name',
          controller: nameController,
          hint: 'Enter appointment name',
          required: true,
        ),
        const SizedBox(height: 15),

        AppointmentFormField(
          label: 'Duration (hours)',
          controller: durationController,
          hint: 'Enter duration',
          required: true,
        ),
        const SizedBox(height: 15),

        if (isLoadingTimezones)
          const LinearProgressIndicator()
        else if (timezones.isEmpty)
          const Text('Unable to load timezones.')
        else
          AppointmentFormDropdown(
            label: 'Timezone',
            value: timezone ?? '',
            options: timezones,
            onChanged: onTimezoneChanged,
          ),

        const AppointmentSectionTitle(title: 'Scheduling'),

        AppointmentFormDropdown(
          label: 'Schedule Based On',
          value: scheduleBasedOn,
          options: const {
            'users': 'Users',
            'resources': 'Resources',
          },
          onChanged: onScheduleBasedOnChanged,
        ),
        const SizedBox(height: 8),

        memberSelector,

        const SizedBox(height: 15),

        AppointmentFormDropdown(
          label: 'Assignment Method',
          value: assignmentMethod,
          options: const {
            'auto': 'Automatically',
            'manual': 'By visitor',
          },
          onChanged: onAssignmentMethodChanged,
        ),
        const SizedBox(height: 15),
        AppointmentFormDropdown(
          label: 'Slot Scheduling',
          value: slotScheduling,
          options: const {
            'weekly': 'Weekly',
            'flexible': 'Custom / Unique Slots',
          },
          onChanged: (value) {
            onSlotSchedulingChanged(value);

            if (value == 'flexible') {
              _showCustomSlotsDialog(context);
            }
          },
        ),

        if (slotScheduling == 'flexible') ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$selectedSlotCount slot(s) selected',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showCustomSlotsDialog(context),
                icon: const Icon(Icons.edit_calendar),
                label: const Text('Manage Slots'),
              ),
            ],
          ),
        ],

        // AppointmentFormDropdown(
        //   label: 'Slot Scheduling',
        //   value: slotScheduling,
        //   options: const {
        //     'weekly': 'Weekly',
        //     'flexible': 'Custom / Unique Slots',
        //   },
        //   onChanged: onSlotSchedulingChanged,
        // ),
        //
        // if (slotScheduling == 'flexible') ...[
        //   const AppointmentSectionTitle(
        //     title: 'Custom Available Slots',
        //   ),
        //   const Text(
        //     'Select the dates and times when this appointment can be booked.',
        //     style: TextStyle(fontSize: 12, color: Colors.grey),
        //   ),
        //   const SizedBox(height: 12),
        //   NonRepeatingSlotEditor(
        //     onChanged: onSlotsChanged,
        //   ),
        //   const SizedBox(height: 8),
        //   Text('$selectedSlotCount slot(s) selected'),
        // ],

        const AppointmentSectionTitle(title: 'Booking Rules'),

        AppointmentFormField(
          label: 'Minimum Booking Notice (hours)',
          controller: minScheduleController,
          hint: 'Enter hours',
        ),
        const SizedBox(height: 15),

        AppointmentFormField(
          label: 'Minimum Cancellation Notice (hours)',
          controller: minCancellationController,
          hint: 'Enter hours',
        ),
        const SizedBox(height: 15),

        AppointmentFormField(
          label: 'Maximum Booking Window (days)',
          controller: maxScheduleDaysController,
          hint: 'Enter days',
        ),

        const AppointmentSectionTitle(title: 'Confirmation'),

        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: AppTheme.primaryColor,
          title: const Text('Allow guests'),
          value: allowGuests,
          onChanged: onAllowGuestsChanged,
        ),

        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: AppTheme.primaryColor,
          title: const Text('Auto confirm'),
          value: autoConfirm,
          onChanged: onAutoConfirmChanged,
        ),

        AppointmentFormField(
          label: 'Confirmation Message',
          controller: confirmationController,
          hint: 'Enter confirmation message',
        ),

        const AppointmentSectionTitle(title: 'Publishing'),

        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: AppTheme.primaryColor,
          title: const Text('Publish appointment type'),
          value: isPublished,
          onChanged: onPublishedChanged,
        ),
      ],
    );
  }
}
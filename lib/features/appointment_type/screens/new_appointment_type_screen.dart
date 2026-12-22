import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointment_type/models/unique_slot_model.dart';
import 'package:mobo_appointment_project/features/appointment_type/providers/appointment_type_provider.dart';
import 'package:mobo_appointment_project/features/appointment_type/services/appointment_type_service.dart';
import 'package:mobo_appointment_project/features/appointment_type/widgets/appointment_member_selector.dart';
import 'package:mobo_appointment_project/features/appointment_type/widgets/appointment_preset_selector.dart';
import 'package:mobo_appointment_project/features/appointment_type/widgets/appointment_type_form.dart';
import 'package:mobo_appointment_project/features/login/provider/auth_provider.dart';
import 'package:mobo_appointment_project/shared/widgets/snack_bar/custom_snack_bar.dart';
import 'package:provider/provider.dart';

class NewAppointmentTypeScreen extends StatefulWidget {
  const NewAppointmentTypeScreen({super.key});

  @override
  State<NewAppointmentTypeScreen> createState() =>
      _NewAppointmentTypeScreenState();
}

class _NewAppointmentTypeScreenState extends State<NewAppointmentTypeScreen> {
  final _nameController = TextEditingController();
  final _durationController = TextEditingController(text: '1');

  final _minScheduleController = TextEditingController(text: '1');
  final _minCancellationController = TextEditingController(text: '1');
  final _maxScheduleDaysController = TextEditingController(text: '15');

  final _confirmationController = TextEditingController();

  String? _timezone;
  String _scheduleBasedOn = 'users';
  String _assignmentMethod = 'auto';
  String _category = 'flexible';
  String _slotScheduling = 'weekly';
  // for template selection .
  String? _selectedTemplateKey;

  bool _allowGuests = false;
  bool _autoConfirm = true;
  bool _isPublished = false;

  bool get _isPresetApplied =>
      context.read<AppointmentTypeProvider>().createdAppointmentTypeId != null;

  List<int> _selectedStaffIds = [];
  List<int> _selectedResourceIds = [];
  List<UniqueSlotModel> _uniqueSlots = [];

  @override
  void initState() {
    super.initState();

    _nameController.addListener(_updateForm);
    _durationController.addListener(_updateForm);
    _minScheduleController.addListener(_updateForm);
    _minCancellationController.addListener(_updateForm);
    _maxScheduleDaysController.addListener(_updateForm);
    // changes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final client = context.read<AuthProvider>().client;

      if (client != null) {
        final provider = context.read<AppointmentTypeProvider>();

        provider.clearPresetState();
        provider.fetchTimezones(client: client);
        provider.fetchAppointmentTemplates(client: client);
      }
    });
  }

  void _updateForm() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.removeListener(_updateForm);
    _durationController.removeListener(_updateForm);
    _minScheduleController.removeListener(_updateForm);
    _minCancellationController.removeListener(_updateForm);
    _maxScheduleDaysController.removeListener(_updateForm);

    _nameController.dispose();
    _durationController.dispose();
    _minScheduleController.dispose();
    _minCancellationController.dispose();
    _maxScheduleDaysController.dispose();
    _confirmationController.dispose();

    super.dispose();
  }

  bool get _isFormValid {
    final duration = double.tryParse(_durationController.text);
    final minSchedule = double.tryParse(_minScheduleController.text);
    final minCancellation = double.tryParse(_minCancellationController.text);
    final maxDays = int.tryParse(_maxScheduleDaysController.text);

    return _nameController.text.trim().isNotEmpty &&
        duration != null &&
        duration > 0 &&
        minSchedule != null &&
        minSchedule >= 0 &&
        minCancellation != null &&
        minCancellation >= 0 &&
        maxDays != null &&
        maxDays > 0;
  }

  Future<void> _onSave() async {
    final provider = context.read<AppointmentTypeProvider>();

    // A preset must be applied before saving.
    if (provider.createdAppointmentTypeId == null) {
      CustomSnackbar.showError(
        context,
        'Please choose and apply an appointment preset first.',
      );
      return;
    }

    if (!_isFormValid || _timezone == null) {
      CustomSnackbar.showError(context, 'Please complete all required fields.');
      return;
    }

    // Validate unique slots before updating the appointment type.
    if (_slotScheduling == 'unique' && _uniqueSlots.isEmpty) {
      CustomSnackbar.showError(
        context,
        'Please add at least one available slot.',
      );
      return;
    }

    final client = context.read<AuthProvider>().client;

    if (client == null) {
      CustomSnackbar.showError(context, 'Unable to connect to the server.');
      return;
    }

    final appointmentTypeId = provider.createdAppointmentTypeId!;
    final isCustom = _slotScheduling == 'flexible';

    final values = {
      'name': _nameController.text.trim(),
      'appointment_duration': double.parse(_durationController.text),
      'appointment_tz': _timezone,
      'schedule_based_on': _scheduleBasedOn,
      'assignment_method': _assignmentMethod,
      // 'category': 'custom',
      // 'category_slot_scheduling': 'flexible',
      'category': isCustom ? 'custom' : 'recurring',
      'category_slot_scheduling': _slotScheduling,
      'min_schedule_hours': double.parse(_minScheduleController.text),
      'min_cancellation_hours': double.parse(_minCancellationController.text),
      'max_schedule_days': int.parse(_maxScheduleDaysController.text),
      'allow_guests': _allowGuests,
      'auto_confirm': _autoConfirm,
      'is_published': _isPublished,
      'message_confirmation': _confirmationController.text.trim(),
      'staff_user_ids': [
        [6, 0, _selectedStaffIds],
      ],
      'resource_ids': [
        [6, 0, _selectedResourceIds],
      ],
    };

    try {
      debugPrint('SAVING CATEGORY: ${values['category']}');
      debugPrint(
        'SAVING SLOT SCHEDULING: ${values['category_slot_scheduling']}',
      );
      // 1. Update appointment type.
      final success = await provider.updateAppointmentType(
        client: client,
        values: values,
      );

      if (!mounted) return;

      if (!success) {
        CustomSnackbar.showError(
          context,
          provider.error ?? 'Unable to save appointment type.',
        );
        return;
      }

      // 2. Save custom slots against the selected appointment type.
      if (_slotScheduling == 'flexible') {
        await provider.saveUniqueSlots(
          client: client,
          appointmentTypeId: appointmentTypeId,
          slots: List<UniqueSlotModel>.from(_uniqueSlots),
        );
      }

      if (!mounted) return;

      // 3. Show success and close the screen.
      CustomSnackbar.showSuccess(
        context,
        'Appointment type updated successfully.',
      );

      debugPrint('CREATE: About to pop screen');

      Navigator.of(context).pop(true);

      debugPrint('CREATE: Pop called');

    } catch (e) {
      if (!mounted) return;

      CustomSnackbar.showError(context, 'Saving failed: $e');
    }
  }

  void _populateFormFromPreset(Map<String, dynamic> record) {
    setState(() {
      _nameController.text = record['name']?.toString() ?? '';

      _durationController.text =
          record['appointment_duration']?.toString() ?? '1';

      _timezone = record['appointment_tz']?.toString();

      _scheduleBasedOn = record['schedule_based_on']?.toString() ?? 'users';

      _assignmentMethod = record['assignment_method']?.toString() ?? 'auto';

      _slotScheduling =
          record['category_slot_scheduling']?.toString() ?? 'weekly';

      _minScheduleController.text =
          record['min_schedule_hours']?.toString() ?? '1';

      _minCancellationController.text =
          record['min_cancellation_hours']?.toString() ?? '1';

      _maxScheduleDaysController.text =
          record['max_schedule_days']?.toString() ?? '15';

      _allowGuests = record['allow_guests'] == true;

      _autoConfirm = record['auto_confirm'] == true;

      _isPublished = record['is_published'] == true;

      _selectedStaffIds = List<int>.from(record['staff_user_ids'] ?? []);

      _selectedResourceIds = List<int>.from(record['resource_ids'] ?? []);

      final confirmation = record['message_confirmation'];

      _confirmationController.text = confirmation is String ? confirmation : '';
    });
  }

  Future<void> _onApplyPreset() async {
    if (_selectedTemplateKey == null) {
      CustomSnackbar.showError(context, 'Please select an appointment preset.');
      return;
    }

    final client = context.read<AuthProvider>().client;

    if (client == null) {
      CustomSnackbar.showError(context, 'Unable to connect to the server.');
      return;
    }

    final provider = context.read<AppointmentTypeProvider>();

    final record = await provider.applyAppointmentTemplate(
      client: client,
      templateKey: _selectedTemplateKey!,
    );

    if (!mounted) return;

    if (record != null) {
      _populateFormFromPreset(record);

      if (!mounted) return;

      final timezoneExists = provider.timezones.any(
        (timezone) => timezone['value'] == _timezone,
      );

      if (!timezoneExists && provider.timezones.isNotEmpty) {
        setState(() {
          _timezone = provider.timezones.first['value'];
        });
      }

      await provider.fetchAvailableStaff(client: client);
      await provider.fetchAppointmentResources(client: client);
      // await AppointmentTypeService().inspectSchedulingFields(client);

      if (!mounted) return;

      CustomSnackbar.showSuccess(context, 'Preset applied successfully.');
    } else {
      CustomSnackbar.showError(
        context,
        provider.error ?? 'Unable to apply appointment preset.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppointmentTypeProvider>();

    final isPresetApplied = provider.createdAppointmentTypeId != null;

    final isBusy =
        provider.isCreating ||
        provider.isUpdatingAppointmentType ||
        provider.isSettingUpTemplate;

    final timezones = <String, String>{
      for (final timezone in provider.timezones)
        timezone['value']!: timezone['label']!,
    };

    final selectedTimezone = timezones.containsKey(_timezone)
        ? _timezone
        : null;

    return Scaffold(
      appBar: AppBar(
        forceMaterialTransparency: true,
        automaticallyImplyLeading: false,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: HugeIcon(icon: HugeIcons.strokeRoundedChevronLeft),
        ),
        title: Text(
          isPresetApplied
              ? 'Configure Appointment Type'
              : 'Choose Appointment Preset',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppointmentPresetSelector(
                templates: provider.appointmentTemplates,
                selectedKey: _selectedTemplateKey,
                isApplied: isPresetApplied,
                isLoading: provider.isLoadingTemplates,
                isApplying: provider.isSettingUpTemplate,
                onSelected: (key) {
                  setState(() {
                    _selectedTemplateKey = key;
                  });

                  provider.selectTemplate(key);
                },
                onApply: _onApplyPreset,
              ),

              if (isPresetApplied) ...[
                const SizedBox(height: 20),

                AppointmentTypeForm(
                  nameController: _nameController,
                  durationController: _durationController,
                  minScheduleController: _minScheduleController,
                  minCancellationController: _minCancellationController,
                  maxScheduleDaysController: _maxScheduleDaysController,
                  confirmationController: _confirmationController,

                  timezone: selectedTimezone,
                  timezones: timezones,
                  isLoadingTimezones: provider.isLoadingTimezones,

                  scheduleBasedOn: _scheduleBasedOn,
                  assignmentMethod: _assignmentMethod,
                  slotScheduling: _slotScheduling,

                  allowGuests: _allowGuests,
                  autoConfirm: _autoConfirm,
                  isPublished: _isPublished,

                  onTimezoneChanged: (value) {
                    setState(() => _timezone = value);
                  },

                  onScheduleBasedOnChanged: (value) {
                    setState(() => _scheduleBasedOn = value);
                  },

                  onAssignmentMethodChanged: (value) {
                    setState(() => _assignmentMethod = value);
                  },

                  onSlotSchedulingChanged: (value) {
                    setState(() {
                      _slotScheduling = value;

                      if (value != 'flexible') {
                        _uniqueSlots.clear();
                      }
                    });
                  },

                  onAllowGuestsChanged: (value) {
                    setState(() => _allowGuests = value);
                  },

                  onAutoConfirmChanged: (value) {
                    setState(() => _autoConfirm = value);
                  },

                  onPublishedChanged: (value) {
                    setState(() => _isPublished = value);
                  },

                  onSlotsChanged: (slots) {
                    setState(() {
                      _uniqueSlots = List<UniqueSlotModel>.from(slots);
                    });
                  },

                  selectedSlotCount: _uniqueSlots.length,

                  memberSelector: _scheduleBasedOn == 'users'
                      ? AppointmentMemberSelector(
                          title: 'Available Staff',
                          description:
                              'Select the staff members who can handle this appointment.',
                          emptyMessage: 'No staff users available.',
                          items: provider.availableStaff,
                          selectedIds: _selectedStaffIds,
                          isLoading: provider.isLoadingStaff,
                          onChanged: (id, selected) {
                            setState(() {
                              if (selected) {
                                _selectedStaffIds.add(id);
                              } else {
                                _selectedStaffIds.remove(id);
                              }
                            });
                          },
                        )
                      : AppointmentMemberSelector(
                          title: 'Available Resources',
                          description:
                              'Select the resources available for this appointment.',
                          emptyMessage: 'No resources available.',
                          items: provider.availableResources,
                          selectedIds: _selectedResourceIds,
                          isLoading: provider.isLoadingResources,
                          onChanged: (id, selected) {
                            setState(() {
                              if (selected) {
                                _selectedResourceIds.add(id);
                              } else {
                                _selectedResourceIds.remove(id);
                              }
                            });
                          },
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: isPresetApplied
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                  onPressed: _isFormValid && selectedTimezone != null && !isBusy
                      ? _onSave
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: isBusy
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            HugeIcon(icon: HugeIcons.strokeRoundedFloppyDisk),
                            const SizedBox(width: 10),
                            const Text('Save Changes'),
                          ],
                        ),
                ),
              ),
            )
          : null,
    );
  }
}

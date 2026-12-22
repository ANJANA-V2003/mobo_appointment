import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointment_type/models/unique_slot_model.dart';
import 'package:mobo_appointment_project/features/appointment_type/providers/appointment_type_provider.dart';
import 'package:mobo_appointment_project/features/appointment_type/widgets/appointment_member_selector.dart';
import 'package:mobo_appointment_project/features/appointment_type/widgets/appointment_type_form.dart';
import 'package:mobo_appointment_project/features/login/provider/auth_provider.dart';
import 'package:mobo_appointment_project/shared/widgets/snack_bar/custom_snack_bar.dart';
import 'package:provider/provider.dart';

class EditAppointmentTypeScreen extends StatefulWidget {
  final int appointmentTypeId;

  const EditAppointmentTypeScreen({super.key, required this.appointmentTypeId});

  @override
  State<EditAppointmentTypeScreen> createState() =>
      _EditAppointmentTypeScreenState();
}

class _EditAppointmentTypeScreenState extends State<EditAppointmentTypeScreen> {
  final _nameController = TextEditingController();
  final _durationController = TextEditingController();

  final _minScheduleController = TextEditingController();
  final _minCancellationController = TextEditingController();
  final _maxScheduleDaysController = TextEditingController();

  final _confirmationController = TextEditingController();

  String? _timezone;
  String _scheduleBasedOn = 'users';
  String _assignmentMethod = 'auto';
  String _slotScheduling = 'weekly';

  bool _allowGuests = false;
  bool _autoConfirm = true;
  bool _isPublished = false;

  bool _isLoading = true;
  bool _isSaving = false;

  List<int> _selectedStaffIds = [];
  List<int> _selectedResourceIds = [];

  // Original slots fetched from Odoo.
  List<UniqueSlotModel> _initialSlots = [];

  // Current slots after user edits.
  List<UniqueSlotModel> _uniqueSlots = [];

  @override
  void initState() {
    super.initState();

    _nameController.addListener(_updateForm);
    _durationController.addListener(_updateForm);
    _minScheduleController.addListener(_updateForm);
    _minCancellationController.addListener(_updateForm);
    _maxScheduleDaysController.addListener(_updateForm);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAppointmentType();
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

  // Handles many2many values returned by Odoo.
  List<int> _readIds(dynamic value) {
    if (value is! List) return [];

    return value
        .map<int?>((item) {
          if (item is int) return item;

          if (item is List && item.isNotEmpty && item.first is int) {
            return item.first as int;
          }

          return null;
        })
        .whereType<int>()
        .toList();
  }

  Future<void> _loadAppointmentType() async {
    final client = context.read<AuthProvider>().client;

    if (client == null) {
      if (!mounted) return;

      setState(() => _isLoading = false);
      CustomSnackbar.showError(context, 'Unable to connect to the server.');
      return;
    }

    final provider = context.read<AppointmentTypeProvider>();

    try {
      // Load dropdown data.
      await provider.fetchTimezones(client: client);
      await provider.fetchAvailableStaff(client: client);
      await provider.fetchAppointmentResources(client: client);

      // Fetch the selected appointment type.
      final record = await provider.fetchAppointmentTypeById(
        client: client,
        appointmentTypeId: widget.appointmentTypeId,
      );

      if (record == null) {
        throw Exception('Appointment type could not be found.');
      }

      _populateForm(record);

      // Fetch existing custom slots.
      final slotIds = _readIds(record['slot_ids']);

      final loadedSlots = await provider.fetchUniqueSlots(
        client: client,
        slotIds: slotIds,
      );

      if (!mounted) return;

      setState(() {
        _initialSlots = List<UniqueSlotModel>.from(loadedSlots);
        _uniqueSlots = List<UniqueSlotModel>.from(loadedSlots);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('LOAD APPOINTMENT TYPE ERROR: $e');

      if (!mounted) return;

      setState(() => _isLoading = false);

      CustomSnackbar.showError(context, 'Unable to load appointment type: $e');
    }
  }

  void _populateForm(Map<String, dynamic> record) {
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

      _selectedStaffIds = _readIds(record['staff_user_ids']);
      _selectedResourceIds = _readIds(record['resource_ids']);

      final confirmation = record['message_confirmation'];

      _confirmationController.text = confirmation is String ? confirmation : '';
    });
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
    if (!_isFormValid || _timezone == null) {
      CustomSnackbar.showError(context, 'Please complete all required fields.');
      return;
    }

    // Custom scheduling requires at least one slot.
    if (_slotScheduling == 'flexible' && _uniqueSlots.isEmpty) {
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

    final provider = context.read<AppointmentTypeProvider>();

    final isCustom = _slotScheduling == 'flexible';

    final values = {
      'name': _nameController.text.trim(),
      'appointment_duration': double.parse(_durationController.text),
      'appointment_tz': _timezone,
      'schedule_based_on': _scheduleBasedOn,
      'assignment_method': _assignmentMethod,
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

    setState(() => _isSaving = true);
    try {
      debugPrint('EDIT: Starting appointment type update');

      final success = await provider.updateAppointmentType(
        client: client,
        values: values,
      );

      debugPrint('EDIT: Update result = $success');

      if (!mounted) return;

      if (!success) {
        throw Exception(
          provider.error ?? 'Unable to update appointment type.',
        );
      }

      debugPrint('EDIT: Starting slot synchronization');

      await provider.syncUniqueSlots(
        client: client,
        appointmentTypeId: widget.appointmentTypeId,
        initialSlots: _initialSlots,
        updatedSlots: _uniqueSlots,
        isFlexible: isCustom,
      );

      debugPrint('EDIT: Slot synchronization completed');

      if (!mounted) return;

      CustomSnackbar.showSuccess(
        context,
        'Appointment type updated successfully.',
      );

      debugPrint('EDIT: About to pop screen');

      final navigator = Navigator.of(context);

      debugPrint('Before pop: ${navigator.canPop()}');

      navigator.pop(true);

      debugPrint('After pop called');
      debugPrint(
        'EDIT ROUTE: ${ModalRoute.of(context)?.settings.name}',
      );

      debugPrint(
        'EDIT NAVIGATOR: ${Navigator.of(context)}',
      );

      Navigator.of(context).pop(true);

    } catch (e, stackTrace) {
      debugPrint('EDIT ERROR: $e');
      debugPrint('$stackTrace');

      if (!mounted) return;

      CustomSnackbar.showError(context, 'Saving failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }

    // try {
    //   // 1. Update appointment type fields.
    //   final success = await provider.updateAppointmentType(
    //     client: client,
    //     values: values,
    //   );
    //
    //   if (!mounted) return;
    //
    //   if (!success) {
    //     throw Exception(provider.error ?? 'Unable to update appointment type.');
    //   }
    //
    //   // 2. Synchronize custom slots.
    //   await provider.syncUniqueSlots(
    //     client: client,
    //     appointmentTypeId: widget.appointmentTypeId,
    //     initialSlots: _initialSlots,
    //     updatedSlots: _uniqueSlots,
    //     isFlexible: isCustom,
    //   );
    //
    //   if (!mounted) return;
    //
    //   CustomSnackbar.showSuccess(
    //     context,
    //     'Appointment type updated successfully.',
    //   );
    //
    //   // Return true so the previous list screen can refresh.
    //   if (!mounted) return;
    //   Navigator.pop(context, true);
    //
    // } catch (e) {
    //   debugPrint('EDIT APPOINTMENT TYPE ERROR: $e');
    //
    //   if (!mounted) return;
    //
    //   CustomSnackbar.showError(context, 'Saving failed: $e');
    //
    //   setState(() => _isSaving = false);
    // } finally {
    //   if (mounted) {
    //     setState(() => _isSaving = false);
    //   }
    // }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppointmentTypeProvider>();

    final timezones = <String, String>{
      for (final timezone in provider.timezones)
        timezone['value']!: timezone['label']!,
    };

    final selectedTimezone = timezones.containsKey(_timezone)
        ? _timezone
        : null;

    final isBusy = _isSaving || provider.isUpdatingAppointmentType;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          forceMaterialTransparency: true,
          automaticallyImplyLeading: false,
          leading: IconButton(
            onPressed: () => context.pop(),
            icon: HugeIcon(icon: HugeIcons.strokeRoundedChevronLeft),
          ),
          title: const Text(
            'Edit Appointment Type',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        body: Center(
          child: LoadingAnimationWidget.staggeredDotsWave(
            color: AppTheme.primaryColor,
            size: 50,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        forceMaterialTransparency: true,
        automaticallyImplyLeading: false,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: HugeIcon(icon: HugeIcons.strokeRoundedChevronLeft),
        ),
        title: const Text(
          'Edit Appointment Type',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: AppointmentTypeForm(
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

                // Do not clear _uniqueSlots here.
                // We need the original slots to delete them
                // if the user saves as Weekly.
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

            initialSlots: _uniqueSlots,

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
                          if (!_selectedStaffIds.contains(id)) {
                            _selectedStaffIds.add(id);
                          }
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
                          if (!_selectedResourceIds.contains(id)) {
                            _selectedResourceIds.add(id);
                          }
                        } else {
                          _selectedResourceIds.remove(id);
                        }
                      });
                    },
                  ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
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
                      // HugeIcon(icon: HugeIcons.strokeRoundedFloppyDisk),
                      // const SizedBox(width: 10),
                      const Text('Save Changes'),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

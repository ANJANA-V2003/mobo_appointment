import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointments/providers/appointment_booking_provider.dart';
import 'package:mobo_appointment_project/features/booking/widgets/booking_text_fields.dart';
import 'package:mobo_appointment_project/features/login/provider/auth_provider.dart';
import 'package:mobo_appointment_project/features/resources/models/resource_model.dart';
import 'package:mobo_appointment_project/shared/widgets/snack_bar/custom_snack_bar.dart';
import 'package:odoo_rpc/odoo_rpc.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class NewBookingScreen extends StatefulWidget {
  const NewBookingScreen({
    super.key,
    this.onBookingCreated,
    //
    this.initialResource,
    this.initialStart,
    this.initialEnd,
  });
  final VoidCallback? onBookingCreated;
  //
  final ResourceModel? initialResource;
  final DateTime? initialStart;
  final DateTime? initialEnd;

  @override
  State<NewBookingScreen> createState() => _NewBookingScreenState();

}

class _NewBookingScreenState extends State<NewBookingScreen> {
  final LayerLink _attendeeLayerLink = LayerLink();
  final TextEditingController _attendeeController = TextEditingController();
  final GlobalKey _attendeeFieldKey = GlobalKey();

  OverlayEntry? _attendeeOverlay;

  List<Map<String, dynamic>> _selectedAttendees = [];

  // Appointment Type
  final LayerLink _appointmentTypeLayerLink = LayerLink();
  final GlobalKey _appointmentTypeFieldKey = GlobalKey();
  final TextEditingController _appointmentTypeController =
      TextEditingController();

  OverlayEntry? _appointmentTypeOverlay;

  Map<String, dynamic>? _selectedAppointmentType;

  // Appointment Name
  final TextEditingController _appointmentNameController =
      TextEditingController();

  // Schedule
  final TextEditingController _startDateController = TextEditingController();
  final TextEditingController _endDateController = TextEditingController();

  final TextEditingController _startTimeController = TextEditingController();
  final TextEditingController _endTimeController = TextEditingController();

  DateTime? _selectedStartDate;
  DateTime? _selectedEndDate;

  TimeOfDay? _selectedStartTime;
  TimeOfDay? _selectedEndTime;

  final LayerLink _organizerLayerLink = LayerLink();
  final GlobalKey _organizerFieldKey = GlobalKey();
  final TextEditingController _organizerController = TextEditingController();

  OverlayEntry? _organizerOverlay;

  Map<String, dynamic>? _selectedOrganizer;

  final TextEditingController _notesController = TextEditingController();

  final TextEditingController _attendeeSearchController =
      TextEditingController();

  //
  final TextEditingController _resourceController = TextEditingController();

  Timer? _attendeeSearchDebounce;
  bool _isCreatingBooking = false;

  void _onAttendeeSearchChanged(String value) {
    _attendeeSearchDebounce?.cancel();

    _attendeeSearchDebounce = Timer(
      const Duration(milliseconds: 400),
      () async {
        final client = context.read<AuthProvider>().client;

        if (client == null || !mounted) return;

        await context.read<AppointmentBookingProvider>().searchAttendees(
          client: client,
          search: value,
        );
      },
    );
  }


  @override
  void dispose() {
    _attendeeOverlay?.remove();
    _attendeeController.dispose();

    _appointmentTypeOverlay?.remove();
    _appointmentTypeController.dispose();
    _appointmentNameController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
    _organizerOverlay?.remove();
    _organizerController.dispose();
    _notesController.dispose();
    _attendeeSearchDebounce?.cancel();
    _attendeeSearchController.dispose();
    _resourceController.dispose();
    super.dispose();
  }

  void _showAttendeeOverlay() {
    if (_attendeeOverlay != null) return;

    _attendeeOverlay = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  _attendeeOverlay?.remove();
                  _attendeeOverlay = null;
                  _attendeeSearchController.clear();
                },
                child: Container(color: Colors.transparent),
              ),
            ),

            CompositedTransformFollower(
              link: _attendeeLayerLink,
              showWhenUnlinked: false,
              offset: const Offset(0, 55),
              child: Material(
                color: Colors.white,
                elevation: 5,
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 350,
                  height: 300,
                  child: Column(
                    children: [
                      // Search bar
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: TextField(
                          controller: _attendeeSearchController,
                          onChanged: _onAttendeeSearchChanged,
                          decoration: InputDecoration(
                            // filled: true,
                            // fillColor: Colors.grey.shade300,
                            hintText: 'Search attendees...',
                            prefixIcon: Padding(
                              padding: const EdgeInsets.all(15),
                              child: HugeIcon(
                                icon: HugeIcons.strokeRoundedSearch02,
                                size: 10,
                              ),
                            ),
                            suffixIcon: IconButton(
                              icon: Padding(
                                padding: const EdgeInsets.all(10),
                                child: HugeIcon(
                                  icon: HugeIcons.strokeRoundedCancel01,
                                  size: 18,
                                ),
                              ),
                              onPressed: () {
                                _attendeeSearchController.clear();
                                _onAttendeeSearchChanged('');
                                _attendeeOverlay?.markNeedsBuild();
                              },
                            ),
                            isDense: true,
                            border: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: Colors.grey.shade50,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),

                      const Divider(height: 1),

                      Expanded(
                        child: Consumer<AppointmentBookingProvider>(
                          builder: (context, provider, child) {
                            final isSearching = _attendeeSearchController.text
                                .trim()
                                .isNotEmpty;

                            final attendees = isSearching
                                ? provider.attendeeSearchResults
                                : provider.attendees.take(10).toList();

                            if (provider.isLoadingAttendees && !isSearching) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            if (isSearching && provider.isSearchingAttendees) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            if (attendees.isEmpty) {
                              return const Center(
                                child: Text('No attendees found'),
                              );
                            }

                            return ListView.builder(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              itemCount: attendees.length,
                              itemBuilder: (context, index) {
                                final attendee = attendees[index];

                                final partner = attendee['partner_id'];
                                final partnerId =
                                    partner is List && partner.isNotEmpty
                                    ? partner[0] as int
                                    : null;

                                if (partnerId == null) {
                                  return const SizedBox.shrink();
                                }

                                final isSelected = _selectedAttendees.any(
                                  (item) => item['partner_id'][0] == partnerId,
                                );

                                return CheckboxListTile(
                                  value: isSelected,
                                  title: Text(
                                    attendee['display_name'] ??
                                        attendee['common_name'] ??
                                        'Unknown',
                                  ),
                                  dense: true,
                                  onChanged: (selected) {
                                    setState(() {
                                      if (selected == true) {
                                        if (!isSelected) {
                                          _selectedAttendees.add(attendee);
                                        }
                                      } else {
                                        _selectedAttendees.removeWhere(
                                          (item) =>
                                              item['partner_id'][0] ==
                                              partnerId,
                                        );
                                      }

                                      _attendeeController.text =
                                          '${_selectedAttendees.length} attendee(s) selected';
                                    });

                                    _attendeeOverlay?.markNeedsBuild();
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_attendeeOverlay!);
    _loadAttendees();
  }

  Future<List<Map<String, dynamic>>> searchAttendees({
    required OdooClient client,
    required String search,
  }) async {
    final result = await client.callKw({
      'model': 'calendar.attendee',
      'method': 'search_read',
      'args': [
        [
          ['partner_id', '!=', false],
          '|',
          ['partner_id.name', 'ilike', search],
          ['email', 'ilike', search],
        ],
      ],
      'kwargs': {
        'fields': ['partner_id', 'display_name', 'common_name', 'email'],
        'limit': 30,
        'order': 'id desc',
      },
    });

    final attendees = <Map<String, dynamic>>[];
    final addedPartnerIds = <int>{};

    for (final item in result) {
      final attendee = Map<String, dynamic>.from(item);
      final partner = attendee['partner_id'];

      if (partner is List && partner.isNotEmpty) {
        final partnerId = partner[0] as int;

        if (addedPartnerIds.add(partnerId)) {
          attendees.add(attendee);
        }
      }
    }

    return attendees;
  }

  Future<void> _loadAttendees() async {
    final client = context.read<AuthProvider>().client;

    if (client == null) return;

    await context.read<AppointmentBookingProvider>().fetchAllAttendees(
      client: client,
    );

    _attendeeOverlay?.markNeedsBuild();
  }

  void _showAppointmentTypeOverlay() {
    if (_appointmentTypeOverlay != null) {
      _appointmentTypeOverlay!.remove();
      _appointmentTypeOverlay = null;
      return;
    }

    final renderBox =
        _appointmentTypeFieldKey.currentContext!.findRenderObject()
            as RenderBox;

    final fieldSize = renderBox.size;

    _appointmentTypeOverlay = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            // Detect outside tap
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  _appointmentTypeOverlay?.remove();
                  _appointmentTypeOverlay = null;
                },
                child: Container(color: Colors.transparent),
              ),
            ),

            // Appointment type dropdown
            Positioned(
              width: fieldSize.width,
              child: CompositedTransformFollower(
                link: _appointmentTypeLayerLink,
                showWhenUnlinked: false,
                offset: Offset(0, fieldSize.height + 5),
                child: Material(
                  color: Colors.white,
                  elevation: 8,
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 250,
                    child: Consumer<AppointmentBookingProvider>(
                      builder: (context, provider, child) {
                        if (provider.isLoadingAppointmentTypes) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        if (provider.appointmentTypes.isEmpty) {
                          return const Center(
                            child: Text('No appointment types found'),
                          );
                        }

                        return ListView.builder(
                          padding: EdgeInsets.zero,
                          itemCount: provider.appointmentTypes.length,
                          itemBuilder: (context, index) {
                            final type = provider.appointmentTypes[index];

                            return ListTile(
                              title: Text(type['name']?.toString() ?? ''),
                              onTap: () {
                                setState(() {
                                  _selectedAppointmentType = type;
                                  _appointmentTypeController.text =
                                      type['name']?.toString() ?? '';
                                });

                                _loadStaffUsers();

                                _appointmentTypeOverlay?.remove();
                                _appointmentTypeOverlay = null;
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_appointmentTypeOverlay!);
    _loadAppointmentTypes();
  }

  Future<void> _loadAppointmentTypes() async {
    final authProvider = context.read<AuthProvider>();
    final client = authProvider.client;

    if (client == null) return;

    await context.read<AppointmentBookingProvider>().fetchAppointmentTypes(
      client: client,
    );

    _appointmentTypeOverlay?.markNeedsBuild();
  }

  Future<void> _selectDate({required bool isStartDate}) async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: isStartDate
          ? _selectedStartDate ?? DateTime.now()
          : _selectedEndDate ?? _selectedStartDate ?? DateTime.now(),
      firstDate: isStartDate
          ? DateTime.now()
          : _selectedStartDate ?? DateTime.now(),
      lastDate: DateTime(2035),
      // change the colors
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary:
                  AppTheme.primaryColor, // Selected day circle & header accents
              onPrimary: Colors.white, // Text inside the selected day circle
              surface: Colors.white, // Dialog background color
              onSurface: Colors.black, // Calendar numbers & header text color
            ),
            datePickerTheme: DatePickerThemeData(
              dividerColor: AppTheme.primaryColor,
              headerBackgroundColor: AppTheme.primaryColor, // Header background
              headerForegroundColor: Colors
                  .white, // "Select Start Date", "Tue, Dec 1", and pencil icon
              surfaceTintColor: Colors
                  .transparent, // Keeps the bottom calendar area pure white
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor:
                    AppTheme.primaryColor, // "CANCEL" and "OK" button text
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (selectedDate == null) return;

    setState(() {
      if (isStartDate) {
        _selectedStartDate = selectedDate;
        _startDateController.text =
            '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}';

        if (_selectedEndDate != null &&
            _selectedEndDate!.isBefore(selectedDate)) {
          _selectedEndDate = null;
          _endDateController.clear();
        }
      } else {
        _selectedEndDate = selectedDate;
        _endDateController.text =
            '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}';
      }
    });
  }

  Future<void> _selectTime({required bool isStartTime}) async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: isStartTime
          ? _selectedStartTime ?? TimeOfDay.now()
          : _selectedEndTime ??
                (_selectedStartTime != null
                    ? _selectedStartTime!.replacing(
                        hour: (_selectedStartTime!.hour + 1) % 24,
                      )
                    : TimeOfDay.now()),

      // _selectedEndTime ?? _selectedStartTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary:
                  AppTheme.primaryColor, // Selected day circle & header accents
              onPrimary: Colors.white, // Text inside the selected day circle
              surface: Colors.white, // Dialog background color
              onSurface: Colors.black, // Calendar numbers & header text color
            ),

            timePickerTheme: TimePickerThemeData(
              dayPeriodColor: WidgetStateColor.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? Color(0xFFFAB9D2)
                    : Colors.white,
              ),
            ),

            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor:
                    AppTheme.primaryColor, // "CANCEL" and "OK" button text
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (selectedTime == null) return;

    setState(() {
      if (isStartTime) {
        _selectedStartTime = selectedTime;
        _startTimeController.text = selectedTime.format(context);

        // Clear end time if it is earlier than or equal to start time.
        if (_selectedEndTime != null) {
          final startMinutes = selectedTime.hour * 60 + selectedTime.minute;
          final endMinutes =
              _selectedEndTime!.hour * 60 + _selectedEndTime!.minute;

          if (_selectedEndDate == null ||
              _selectedStartDate == null ||
              _selectedEndDate!.isAtSameMomentAs(_selectedStartDate!)) {
            if (endMinutes <= startMinutes) {
              _selectedEndTime = null;
              _endTimeController.clear();
            }
          }
        }
      } else {
        _selectedEndTime = selectedTime;
        _endTimeController.text = selectedTime.format(context);
      }
    });
  }

  DateTime? _combineDateAndTime(DateTime? date, TimeOfDay? time) {
    if (date == null || time == null) return null;

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  bool _validateSchedule() {
    if (_selectedStartDate == null ||
        _selectedEndDate == null ||
        _selectedStartTime == null ||
        _selectedEndTime == null) {
      _showError('Please select all date and time fields');
      return false;
    }

    final start = _combineDateAndTime(_selectedStartDate, _selectedStartTime)!;

    final end = _combineDateAndTime(_selectedEndDate, _selectedEndTime)!;

    if (!end.isAfter(start)) {
      _showError('End date and time must be after the start');
      return false;
    }

    return true;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _loadStaffUsers() async {
    final authProvider = context.read<AuthProvider>();
    final bookingProvider = context.read<AppointmentBookingProvider>();

    final client = authProvider.client;
    final appointmentTypeId = _selectedAppointmentType?['id'];

    if (client == null || appointmentTypeId == null) return;

    // Clear the previous organizer selection.
    setState(() {
      _selectedOrganizer = null;
      _organizerController.clear();
    });

    await bookingProvider.fetchStaffUsersForAppointmentType(
      client: client,
      appointmentTypeId: appointmentTypeId as int,
    );

    debugPrint('Selected Appointment Type ID: $appointmentTypeId');
    debugPrint('Logged-in User ID: ${authProvider.userId}');
    debugPrint('Fetched Staff Users: ${bookingProvider.staffUsers}');

    // Select the logged-in user only if they belong to this appointment type.
    if (!mounted) return;

    final userId = authProvider.userId;
    final staffUsers = bookingProvider.staffUsers;

    final currentUser = staffUsers.cast<Map<String, dynamic>?>().firstWhere(
      (staff) => staff?['id'] == userId,
      orElse: () => null,
    );

    setState(() {
      if (currentUser != null) {
        _selectedOrganizer = currentUser;
        _organizerController.text = currentUser['name'] ?? '';
      }
    });
  }

  void _showOrganizerOverlay() {
    _organizerOverlay?.remove();

    _organizerOverlay = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  _organizerOverlay?.remove();
                  _organizerOverlay = null;
                },
                child: Container(color: Colors.transparent),
              ),
            ),
            CompositedTransformFollower(
              link: _organizerLayerLink,
              showWhenUnlinked: false,
              offset: const Offset(0, 55),
              child: Material(
                color: Colors.white,
                elevation: 4,
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 350,
                  height: 220,
                  child: Consumer<AppointmentBookingProvider>(
                    builder: (context, provider, child) {
                      if (provider.isLoadingStaffUsers) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (provider.staffUsers.isEmpty) {
                        return const Center(child: Text('No organizers found'));
                      }

                      return ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: provider.staffUsers.length,
                        itemBuilder: (context, index) {
                          final user = provider.staffUsers[index];
                          final isSelected =
                              _selectedOrganizer?['id'] == user['id'];

                          return ListTile(
                            title: Text(user['name']?.toString() ?? ''),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check,
                                    color: Color(0xFFC03355),
                                  )
                                : null,
                            onTap: () {
                              setState(() {
                                _selectedOrganizer = user;
                                _organizerController.text =
                                    user['name']?.toString() ?? '';
                              });

                              _organizerOverlay?.remove();
                              _organizerOverlay = null;
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_organizerOverlay!);
    // _loadStaffUsers();
  }

  bool _validateBooking() {
    if (_selectedAppointmentType == null) {
      _showError('Please select an appointment type');
      return false;
    }

    if (_appointmentNameController.text.trim().isEmpty) {
      _showError('Please enter an appointment name');
      return false;
    }

    if (_selectedOrganizer == null) {
      _showError('Please select an organizer');
      return false;
    }

    final organizerPartner = _selectedOrganizer!['partner_id'];

    if (organizerPartner is! List || organizerPartner.isEmpty) {
      _showError('Organizer partner information is missing');
      return false;
    }

    if (!_validateSchedule()) {
      return false;
    }

    return true;
  }

  Future<void> _createBooking() async {
    if (!_validateBooking()) return;
    setState(() {
      _isCreatingBooking = true;
    });

    final authProvider = context.read<AuthProvider>();
    final bookingProvider = context.read<AppointmentBookingProvider>();

    final client = authProvider.client;

    if (client == null) {
      _showError('Not connected to Odoo');
      return;
    }

    try {
      final organizerId = _selectedOrganizer!['id'] as int;
      final organizerPartner = _selectedOrganizer!['partner_id'] as List;

      // Include organizer and selected attendees.
      final partnerIds = <int>{organizerPartner[0] as int};

      for (final attendee in _selectedAttendees) {
        final partner = attendee['partner_id'];

        if (partner is List && partner.isNotEmpty) {
          partnerIds.add(partner[0] as int);
        }
      }

      final start = _combineDateAndTime(
        _selectedStartDate,
        _selectedStartTime,
      )!;

      final end = _combineDateAndTime(_selectedEndDate, _selectedEndTime)!;

      // 1. Create calendar event.
      final eventId = await bookingProvider.createCalendarEvent(
        client: client,
        name: _appointmentNameController.text.trim(),
        appointmentTypeId: _selectedAppointmentType!['id'] as int,
        organizerId: organizerId,
        attendeePartnerIds: partnerIds.toList(),
        start: start,
        end: end,
        notes: _notesController.text.trim(),
      );

      // 2. Create linked appointment booking line.
      // await bookingProvider.createAppointmentBookingLine(
      //   client: client,
      //   eventId: eventId,
      //   organizerId: organizerId,
      // );

      await bookingProvider.createAppointmentBookingLine(
        client: client,
        eventId: eventId,
        organizerId: organizerId,
        resourceId: widget.initialResource?.id,
        capacityReserved: 1,
      );

      if (!mounted) return;

      Navigator.pop(context, true);

      CustomSnackbar.showSuccess(context, "Booking Created Successfully");
    } catch (e) {
      debugPrint('Create booking error: $e');

      if (!mounted) return;
      _showError('Unable to create booking: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isCreatingBooking = false;
        });
      }
    }
  }

  bool get _isBookingFormValid {
    if (_selectedAppointmentType == null) return false;

    if (_appointmentNameController.text.trim().isEmpty) {
      return false;
    }

    if (_selectedOrganizer == null) return false;

    final organizerPartner = _selectedOrganizer!['partner_id'];

    if (organizerPartner is! List || organizerPartner.isEmpty) {
      return false;
    }

    if (_selectedStartDate == null ||
        _selectedEndDate == null ||
        _selectedStartTime == null ||
        _selectedEndTime == null) {
      return false;
    }

    final start = _combineDateAndTime(_selectedStartDate, _selectedStartTime)!;

    final end = _combineDateAndTime(_selectedEndDate, _selectedEndTime)!;
    debugPrint('Appointment Type: ${_selectedAppointmentType != null}');
    debugPrint('Appointment Name: ${_appointmentNameController.text}');
    debugPrint('Organizer: ${_selectedOrganizer != null}');
    debugPrint('Start Date: ${_selectedStartDate != null}');
    debugPrint('End Date: ${_selectedEndDate != null}');
    debugPrint('Start Time: ${_selectedStartTime != null}');
    debugPrint('End Time: ${_selectedEndTime != null}');

    return end.isAfter(start);
  }

  Widget _requiredLabel(String text) {
    return RichText(
      text: TextSpan(
        style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        children: [
          TextSpan(text: text),
          const TextSpan(
            text: ' *',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  // @override
  // void initState() {
  //   super.initState();
  //
  //   _appointmentNameController.addListener(() {
  //     if (mounted) setState(() {});
  //   });
  //
  //   WidgetsBinding.instance.addPostFrameCallback((_) {
  //     _loadStaffUsers();
  //   });
  // }

  @override
  void initState() {
    super.initState();

    // Update button validity when appointment name changes.
    _appointmentNameController.addListener(() {
      if (mounted) setState(() {});
    });

    // Set today's date by default.
    final today = DateTime.now();

    final start =
        widget.initialStart ?? DateTime(today.year, today.month, today.day);

    final end = widget.initialEnd;

    _selectedStartDate = DateTime(start.year, start.month, start.day);
    _startDateController.text = DateFormat('dd/MM/yyyy').format(start);

    _selectedStartTime = widget.initialStart != null
        ? TimeOfDay.fromDateTime(start)
        : null;

    _startTimeController.text = widget.initialStart != null
        ? DateFormat('hh:mm a').format(start)
        : '';

    if (end != null) {
      _selectedEndDate = DateTime(end.year, end.month, end.day);
      _endDateController.text = DateFormat('dd/MM/yyyy').format(end);

      _selectedEndTime = TimeOfDay.fromDateTime(end);
      _endTimeController.text = DateFormat('hh:mm a').format(end);
    } else {
      _selectedEndDate = _selectedStartDate;
      _endDateController.text = _startDateController.text;
    }

    _resourceController.text = widget.initialResource?.name ?? '';
    // final today = DateTime.now();
    //
    // _selectedStartDate = DateTime(today.year, today.month, today.day);
    // _selectedEndDate = DateTime(today.year, today.month, today.day);
    //
    // _startDateController.text = DateFormat('dd/MM/yyyy').format(today);
    // _endDateController.text = DateFormat('dd/MM/yyyy').format(today);

    // Load appointment types when dialog opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAppointmentTypes();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 500,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Dialog Header
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'New Booking',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: HugeIcon(icon: HugeIcons.strokeRoundedCancel01),
                  ),
                ],
              ),
            ),

            Divider(height: 1.5, color: Colors.grey.shade200),

            // Scrollable Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _requiredLabel('Attendee'),
                    const SizedBox(height: 8),
                    CompositedTransformTarget(
                      link: _attendeeLayerLink,
                      child: GestureDetector(
                        key: _attendeeFieldKey,
                        onTap: () {
                          _showAttendeeOverlay();
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: _selectedAttendees.isEmpty
                              ? Text(
                                  'Search attendees',
                                  style: TextStyle(color: Colors.grey.shade500),
                                )
                              : Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    ..._selectedAttendees.take(2).map((
                                      attendee,
                                    ) {
                                      return Chip(
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        visualDensity: const VisualDensity(
                                          horizontal: -3,
                                          vertical: -3,
                                        ),
                                        padding: EdgeInsets.zero,
                                        labelPadding: const EdgeInsets.only(
                                          left: 8,
                                          right: 2,
                                        ),

                                        side: BorderSide(
                                          color: AppTheme.primaryColor,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        label: Text(
                                          attendee['display_name'] ??
                                              attendee['common_name'] ??
                                              'Unknown',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        deleteIcon: const Icon(
                                          Icons.close,
                                          size: 16,
                                        ),
                                        onDeleted: () {
                                          final partnerId =
                                              (attendee['partner_id']
                                                  as List)[0];

                                          setState(() {
                                            _selectedAttendees.removeWhere(
                                              (item) =>
                                                  item['partner_id'][0] ==
                                                  partnerId,
                                            );
                                          });

                                          _attendeeOverlay?.markNeedsBuild();
                                        },
                                      );
                                    }),
                                    if (_selectedAttendees.length > 2)
                                      Chip(
                                        backgroundColor: Colors.grey.shade300,
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        visualDensity: const VisualDensity(
                                          horizontal: -3,
                                          vertical: -3,
                                        ),
                                        padding: EdgeInsets.zero,
                                        labelPadding: const EdgeInsets.only(
                                          left: 4,
                                          right: 4,
                                        ),

                                        side: BorderSide(),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        label: Text(
                                          '+${_selectedAttendees.length - 2} more',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey.shade700,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),

                    _requiredLabel("Appointment Type"),
                    const SizedBox(height: 8),

                    CompositedTransformTarget(
                      key: _appointmentTypeFieldKey,
                      link: _appointmentTypeLayerLink,
                      child: BookingTextField(
                        hintText: 'Select Appointment Type',
                        controller: _appointmentTypeController,
                        readOnly: true,
                        suffixIcon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.grey,
                        ),
                        onTap: _showAppointmentTypeOverlay,
                      ),
                    ),

                    const SizedBox(height: 15),

                    _requiredLabel("Appointment Name"),
                    const SizedBox(height: 8),

                    BookingTextField(
                      hintText: 'Enter Name',
                      readOnly: false,
                      controller: _appointmentNameController,
                    ),

                    const SizedBox(height: 15),

                    Text(
                      'Organizer',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),

                    CompositedTransformTarget(
                      key: _organizerFieldKey,
                      link: _organizerLayerLink,
                      child: BookingTextField(
                        hintText: 'Select Organizer',
                        controller: _organizerController,
                        readOnly: true,
                        suffixIcon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.grey,
                        ),
                        onTap: _showOrganizerOverlay,
                      ),
                    ),

                    //
                    const SizedBox(height: 15),

                    _requiredLabel('Resource'),
                    const SizedBox(height: 8),

                    BookingTextField(
                      hintText: 'Selected Resource',
                      controller: _resourceController,
                      readOnly: true,
                    ),

                    //
                    const SizedBox(height: 15),

                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _requiredLabel("Start Date"),
                              const SizedBox(height: 8),

                              BookingTextField(
                                hintText: 'Select Date',
                                controller: _startDateController,
                                readOnly: true,
                                onTap: () => _selectDate(isStartDate: true),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _requiredLabel("Start Time"),
                              const SizedBox(height: 8),

                              BookingTextField(
                                hintText: 'Select Time',
                                controller: _startTimeController,
                                readOnly: true,
                                onTap: () => _selectTime(isStartTime: true),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),

                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _requiredLabel("End Date"),
                              const SizedBox(height: 8),

                              BookingTextField(
                                hintText: "Select Date",
                                controller: _endDateController,
                                readOnly: true,
                                onTap: () => _selectDate(isStartDate: false),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _requiredLabel("End Time"),
                              const SizedBox(height: 8),

                              BookingTextField(
                                hintText: 'Select Time',
                                controller: _endTimeController,
                                readOnly: true,
                                onTap: () => _selectTime(isStartTime: false),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),
                    Text(
                      'Notes',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    BookingTextField(
                      hintText: "Enter Notes",
                      controller: _notesController,
                      readOnly: false,
                    ),
                  ],
                ),
              ),
            ),

            // const Divider(height: 1),

            // Dialog Footer
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_isBookingFormValid && !_isCreatingBooking)
                      ? _createBooking
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC03355),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade400,
                    disabledForegroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isCreatingBooking
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: LoadingAnimationWidget.staggeredDotsWave(
                            color: Colors.white,
                            size: 20,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedCalendarAdd01,
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'Add Booking',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

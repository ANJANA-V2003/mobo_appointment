import 'dart:async';

import 'package:flutter/material.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:hugeicons/hugeicons.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointments/edit_appointment/widgets/edit_booking_dropdown_field.dart';
import 'package:mobo_appointment_project/features/appointments/edit_appointment/widgets/edit_booking_picker_field.dart';
import 'package:mobo_appointment_project/features/appointments/edit_appointment/widgets/edit_booking_schedule_section.dart';
import 'package:mobo_appointment_project/features/appointments/edit_appointment/widgets/edit_booking_section.dart';
import 'package:mobo_appointment_project/features/appointments/edit_appointment/widgets/edit_booking_status_field.dart';
import 'package:mobo_appointment_project/features/appointments/edit_appointment/widgets/edit_booking_text_field.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_booking_model.dart';
import 'package:mobo_appointment_project/features/appointments/providers/appointment_booking_provider.dart';
import 'package:mobo_appointment_project/features/login/provider/auth_provider.dart';
import 'package:mobo_appointment_project/shared/widgets/snack_bar/custom_snack_bar.dart';
import 'package:provider/provider.dart';

class EditAppointmentDetailsScreen extends StatefulWidget {
  final AppointmentBookingModel booking;

  const EditAppointmentDetailsScreen({super.key, required this.booking});

  @override
  State<EditAppointmentDetailsScreen> createState() =>
      _EditAppointmentDetailsScreenState();
}

class _EditAppointmentDetailsScreenState
    extends State<EditAppointmentDetailsScreen> {
  late TextEditingController appointmentTypeController;
  late TextEditingController staffController;
  late TextEditingController videoLinkController;
  late TextEditingController notesController;

  String _selectedStatus = 'booked';

  DateTime? _selectedStartDateTime;
  DateTime? _selectedEndDateTime;

  // changes

  final LayerLink _staffLayerLink = LayerLink();
  final GlobalKey _staffFieldKey = GlobalKey();
  OverlayEntry? _staffOverlay;

  final LayerLink _attendeeLayerLink = LayerLink();
  final GlobalKey _attendeeFieldKey = GlobalKey();

  OverlayEntry? _attendeeOverlay;

  final TextEditingController _attendeeController = TextEditingController();

  final TextEditingController _attendeeSearchController =
      TextEditingController();

  final List<Map<String, dynamic>> _selectedAttendees = [];

  Timer? _attendeeSearchDebounce;

  final TextEditingController _staffSearchController = TextEditingController();

  int? _selectedStaffId;

  String _parseHtml(String value) {
    return html_parser.parse(value).body?.text.trim() ?? '';
  }

  final LayerLink _appointmentTypeLayerLink = LayerLink();
  final GlobalKey _appointmentTypeFieldKey = GlobalKey();

  OverlayEntry? _appointmentTypeOverlay;

  final TextEditingController _appointmentTypeSearchController =
      TextEditingController();

  int? _selectedAppointmentTypeId;
  Map<String, dynamic>? _selectedAppointmentType;

  @override
  void initState() {
    super.initState();

    final booking = widget.booking;

    if (booking.customerId != null) {
      _selectedAttendees.add({
        'partner_id': [booking.customerId, booking.customerName],
        'display_name': booking.customerName,
        'common_name': booking.customerName,
      });
    }

    _attendeeController.text = _selectedAttendees.isEmpty
        ? ''
        : '${_selectedAttendees.length} attendee(s) selected';

    staffController = TextEditingController(text: booking.staffName);
    videoLinkController = TextEditingController(
      text: _getTextValue(booking.videoLink),
    );

    notesController = TextEditingController(
      text: _parseHtml(_getTextValue(booking.notes)),
    );
    _selectedStatus = booking.status;
    _selectedStartDateTime = booking.startDateTime;
    _selectedEndDateTime = booking.endDateTime;
    _selectedStaffId = booking.staffId;

    appointmentTypeController = TextEditingController(
      text: booking.appointmentTypeName,
    );

    _selectedAppointmentTypeId = booking.appointmentTypeId;

    _selectedAppointmentType = {
      'id': booking.appointmentTypeId,
      'name': booking.appointmentTypeName,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadInitialOrganizer();
      }
    });
  }

  @override
  void dispose() {
    appointmentTypeController.dispose();
    staffController.dispose();
    videoLinkController.dispose();
    notesController.dispose();
    _appointmentTypeOverlay?.remove();
    _appointmentTypeSearchController.dispose();
    _staffSearchController.dispose();

    super.dispose();
  }

  int? _selectedOrganizerPartnerId;

  void _syncOrganizerAttendee(Map<String, dynamic> staff) {
    final partner = staff['partner_id'];

    if (partner is! List || partner.isEmpty) return;

    final partnerId = partner[0] as int;

    final partnerName = partner.length > 1
        ? partner[1].toString()
        : staff['name']?.toString() ?? 'Staff';

    setState(() {
      // Remove previous organizer if staff has changed.
      if (_selectedOrganizerPartnerId != null &&
          _selectedOrganizerPartnerId != partnerId) {
        _selectedAttendees.removeWhere((item) {
          final selectedPartner = item['partner_id'];

          return selectedPartner is List &&
              selectedPartner.isNotEmpty &&
              selectedPartner[0] == _selectedOrganizerPartnerId;
        });
      }

      _selectedOrganizerPartnerId = partnerId;

      // Avoid duplicate attendees.
      final alreadyExists = _selectedAttendees.any((item) {
        final selectedPartner = item['partner_id'];

        return selectedPartner is List &&
            selectedPartner.isNotEmpty &&
            selectedPartner[0] == partnerId;
      });

      if (!alreadyExists) {
        _selectedAttendees.add({
          'partner_id': [partnerId, partnerName],
          'display_name': partnerName,
          'common_name': partnerName,
          'is_organizer': true,
        });
      }

      _attendeeController.text =
          '${_selectedAttendees.length} attendee(s) selected';
    });

    _attendeeOverlay?.markNeedsBuild();
  }

  Future<void> _loadInitialOrganizer() async {
    final appointmentTypeId = _selectedAppointmentTypeId;
    final client = context.read<AuthProvider>().client;

    if (client == null || appointmentTypeId == null) return;

    final provider = context.read<AppointmentBookingProvider>();

    await provider.fetchStaffUsersForAppointmentType(
      client: client,
      appointmentTypeId: appointmentTypeId,
    );

    if (!mounted) return;

    final staff = provider.staffUsers.where(
      (item) => item['id'] == _selectedStaffId,
    );

    if (staff.isNotEmpty) {
      _syncOrganizerAttendee(staff.first);
    }
  }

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

        _attendeeOverlay?.markNeedsBuild();
      },
    );
  }

  Future<void> _loadAttendees() async {
    final client = context.read<AuthProvider>().client;
    if (client == null) return;

    await context.read<AppointmentBookingProvider>().fetchAllAttendees(
      client:
          client, // resourceController = TextEditingController(text: booking.resourceName);
    );

    _attendeeOverlay?.markNeedsBuild();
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

                                final isOrganizer =
                                    partnerId == _selectedOrganizerPartnerId;

                                return CheckboxListTile(
                                  value: isSelected,
                                  title: Text(
                                    attendee['display_name'] ??
                                        attendee['common_name'] ??
                                        'Unknown',
                                  ),
                                  dense: true,
                                  onChanged: isOrganizer
                                      ? null
                                      : (selected) {
                                          setState(() {
                                            if (selected == true) {
                                              if (!isSelected) {
                                                _selectedAttendees.add(
                                                  attendee,
                                                );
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

  Widget _buildAttendeeField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Attendees',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 8),
          CompositedTransformTarget(
            link: _attendeeLayerLink,
            child: GestureDetector(
              key: _attendeeFieldKey,
              onTap: _showAttendeeOverlay,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: _selectedAttendees.isEmpty
                    ? Text(
                        'Select attendees',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade500,
                        ),
                      )
                    : Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ..._selectedAttendees.take(2).map((attendee) {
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

                              side: BorderSide(color: AppTheme.primaryColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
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
                              deleteIcon: attendee['is_organizer'] == true
                                  ? null
                                  : const Icon(Icons.close, size: 16),

                              onDeleted: attendee['is_organizer'] == true
                                  ? null
                                  : () {
                                      final partnerId =
                                          (attendee['partner_id'] as List)[0];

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
                                borderRadius: BorderRadius.circular(20),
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
        ],
      ),
    );
  }

  Future<void> _showStaffDropdown() async {
    final appointmentTypeId = _selectedAppointmentTypeId;

    if (appointmentTypeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment type is not available.')),
      );
      return;
    }

    if (_staffOverlay != null) {
      _staffOverlay!.remove();
      _staffOverlay = null;
      return;
    }

    final client = context.read<AuthProvider>().client;

    if (client == null) return;

    final renderBox =
        _staffFieldKey.currentContext!.findRenderObject() as RenderBox;

    final fieldSize = renderBox.size;

    _staffOverlay = OverlayEntry(
      builder: (overlayContext) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  _staffOverlay?.remove();
                  _staffOverlay = null;
                },
                child: Container(color: Colors.transparent),
              ),
            ),
            Positioned(
              width: fieldSize.width,
              child: CompositedTransformFollower(
                link: _staffLayerLink,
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
                        if (provider.isLoadingStaffUsers) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        if (provider.staffUsers.isEmpty) {
                          return const Center(child: Text('No staff found'));
                        }

                        return ListView.builder(
                          itemCount: provider.staffUsers.length,
                          itemBuilder: (context, index) {
                            final staff = provider.staffUsers[index];
                            final id = staff['id'] as int;

                            return ListTile(
                              dense: true,
                              title: Text(staff['name']?.toString() ?? ''),
                              // trailing: _selectedStaffId == id
                              //     ? const Icon(
                              //         Icons.check_circle,
                              //         color: AppTheme.primaryColor,
                              //       )
                              //     : null,
                              onTap: () {
                                setState(() {
                                  _selectedStaffId = id;
                                  staffController.text =
                                      staff['name']?.toString() ?? '';
                                });

                                // Automatically add the selected staff as an attendee.
                                _syncOrganizerAttendee(staff);

                                _staffOverlay?.remove();
                                _staffOverlay = null;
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

    Overlay.of(context).insert(_staffOverlay!);

    await context
        .read<AppointmentBookingProvider>()
        .fetchStaffUsersForAppointmentType(
          client: client,
          appointmentTypeId: appointmentTypeId,
        );

    _staffOverlay?.markNeedsBuild();
  }

  Future<void> _showAppointmentTypeDropdown() async {
    if (_appointmentTypeOverlay != null) {
      _appointmentTypeOverlay!.remove();
      _appointmentTypeOverlay = null;
      return;
    }

    final client = context.read<AuthProvider>().client;
    if (client == null) return;

    _appointmentTypeSearchController.clear();

    _appointmentTypeOverlay = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  _appointmentTypeOverlay?.remove();
                  _appointmentTypeOverlay = null;
                  _appointmentTypeSearchController.clear();
                },
                child: Container(color: Colors.transparent),
              ),
            ),

            CompositedTransformFollower(
              link: _appointmentTypeLayerLink,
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
                          controller: _appointmentTypeSearchController,
                          onChanged: (_) {
                            _appointmentTypeOverlay?.markNeedsBuild();
                          },
                          decoration: InputDecoration(
                            hintText: 'Search appointment types...',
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
                                _appointmentTypeSearchController.clear();
                                _appointmentTypeOverlay?.markNeedsBuild();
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
                            final search = _appointmentTypeSearchController.text
                                .trim()
                                .toLowerCase();

                            final filteredTypes = provider.appointmentTypes
                                .where((type) {
                              final name =
                                  type['name']?.toString().toLowerCase() ??
                                      '';
                              return name.contains(search);
                            })
                                .toList();

                            if (filteredTypes.isEmpty) {
                              return const Center(
                                child: Text('No appointment types found'),
                              );
                            }

                            return ListView.builder(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              itemCount: filteredTypes.length,
                              itemBuilder: (context, index) {
                                final type = filteredTypes[index];
                                final id = type['id'] as int;

                                final isSelected =
                                    _selectedAppointmentTypeId == id;

                                return ListTile(
                                  dense: true,
                                  title: Text(
                                    type['name']?.toString() ?? 'Unknown',
                                  ),
                                  // trailing: isSelected
                                  //     ? const Icon(
                                  //   Icons.check_circle,
                                  //   color: AppTheme.primaryColor,
                                  // )
                                  //     : null,
                                  onTap: () {
                                    setState(() {
                                      _selectedAppointmentTypeId = id;
                                      _selectedAppointmentType = type;
                                      appointmentTypeController.text =
                                          type['name']?.toString() ?? '';

                                      // Remove previous organizer.
                                      if (_selectedOrganizerPartnerId != null) {
                                        _selectedAttendees.removeWhere((item) {
                                          final partner = item['partner_id'];

                                          return partner is List &&
                                              partner.isNotEmpty &&
                                              partner[0] ==
                                                  _selectedOrganizerPartnerId;
                                        });
                                      }

                                      _selectedOrganizerPartnerId = null;
                                      _selectedStaffId = null;
                                      staffController.clear();

                                      _attendeeController.text =
                                      '${_selectedAttendees.length} attendee(s) selected';
                                    });

                                    _appointmentTypeOverlay?.remove();
                                    _appointmentTypeOverlay = null;

                                    // Refresh staff for the selected type.
                                    context
                                        .read<AppointmentBookingProvider>()
                                        .fetchStaffUsersForAppointmentType(
                                      client: client,
                                      appointmentTypeId: id,
                                    );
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

    Overlay.of(context).insert(_appointmentTypeOverlay!);

    await context.read<AppointmentBookingProvider>().fetchAppointmentTypes(
      client: client,
    );

    _appointmentTypeOverlay?.markNeedsBuild();
  }


  String _formatDate(DateTime? date) {
    if (date == null) return '';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatTime(DateTime? date) {
    if (date == null) return '';

    return TimeOfDay.fromDateTime(date).format(context);
  }

  String _getTextValue(dynamic value) {
    if (value == null || value == false) {
      return '';
    }

    final text = value.toString().trim();

    if (text == 'false') {
      return '';
    }

    return text;
  }

  Future<void> _selectDate({required bool isStart}) async {
    final current = isStart ? _selectedStartDateTime : _selectedEndDateTime;

    final initialDate = current ?? DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (date == null || !mounted) return;

    setState(() {
      final oldValue = isStart ? _selectedStartDateTime : _selectedEndDateTime;

      final updated = DateTime(
        date.year,
        date.month,
        date.day,
        oldValue?.hour ?? 9,
        oldValue?.minute ?? 0,
      );

      if (isStart) {
        _selectedStartDateTime = updated;
      } else {
        _selectedEndDateTime = updated;
      }
    });
  }

  Future<void> _selectTime({required bool isStart}) async {
    final current = isStart ? _selectedStartDateTime : _selectedEndDateTime;

    final initialTime = current != null
        ? TimeOfDay.fromDateTime(current)
        : const TimeOfDay(hour: 9, minute: 0);

    final time = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryColor,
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

    if (time == null || !mounted) return;

    setState(() {
      final oldValue = current ?? DateTime.now();

      final updated = DateTime(
        oldValue.year,
        oldValue.month,
        oldValue.day,
        time.hour,
        time.minute,
      );

      if (isStart) {
        _selectedStartDateTime = updated;
      } else {
        _selectedEndDateTime = updated;
      }
    });
  }

  Widget _buildSummaryCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Attendee section
        EditBookingSection(
          title: 'Attendee Details',
          children: [_buildAttendeeField()],
        ),

        // Appointment details
        EditBookingSection(
          title: 'Appointment Details',
          children: [
            EditBookingDropdownField(
              label: 'Appointment Type',
              value: appointmentTypeController.text,
              fieldKey: _appointmentTypeFieldKey,
              layerLink: _appointmentTypeLayerLink,
              onTap: _showAppointmentTypeDropdown,
            ),
            EditBookingDropdownField(
              label: 'Staff',
              value: staffController.text,
              fieldKey: _staffFieldKey,
              layerLink: _staffLayerLink,
              onTap: _showStaffDropdown,
            ),
            EditBookingStatusField(
              selectedStatus: _selectedStatus,
              onChanged: (value) {
                setState(() {
                  _selectedStatus = value;
                });
              },
            ),
          ],
        ),

        // Schedule section - four separate fields
        EditBookingScheduleSection(
          startDate: _formatDate(_selectedStartDateTime),
          endDate: _formatDate(_selectedEndDateTime),
          startTime: _formatTime(_selectedStartDateTime),
          endTime: _formatTime(_selectedEndDateTime),
          onStartDateTap: () => _selectDate(isStart: true),
          onEndDateTap: () => _selectDate(isStart: false),
          onStartTimeTap: () => _selectTime(isStart: true),
          onEndTimeTap: () => _selectTime(isStart: false),
        ),

        // Additional information
        EditBookingSection(
          title: 'Additional Information',
          children: [
            EditBookingTextField(
              label: 'Meeting Link',
              controller: videoLinkController,
              hint: 'Enter meeting URL',
            ),
            EditBookingTextField(
              label: 'Meeting Notes',
              controller: notesController,
              hint: 'Enter meeting notes',
              maxLines: 4,
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _saveChanges() async {
    final client = context.read<AuthProvider>().client;

    if (client == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to connect to the server.')),
      );
      return;
    }

    if (_selectedAttendees.isEmpty) {
      _showValidationMessage('Please select at least one attendee.');
      return;
    }

    if (_selectedAppointmentTypeId == null) {
      _showValidationMessage('Please select an appointment type.');
      return;
    }

    if (_selectedStaffId == null) {
      _showValidationMessage('Please select a staff member.');
      return;
    }

    if (_selectedStartDateTime == null || _selectedEndDateTime == null) {
      _showValidationMessage('Please select the start and end date.');
      return;
    }

    if (!_selectedEndDateTime!.isAfter(_selectedStartDateTime!)) {
      _showValidationMessage('End time must be after start time.');
      return;
    }

    try {
      final attendeePartnerIds = _selectedAttendees
          .map((attendee) {
            final partner = attendee['partner_id'];
            return partner is List && partner.isNotEmpty
                ? partner[0] as int
                : null;
          })
          .whereType<int>()
          .toSet()
          .toList();

      if (attendeePartnerIds.isEmpty) {
        _showValidationMessage('Please select valid attendees.');
        return;
      }
      await context.read<AppointmentBookingProvider>().updateAppointment(
        client: client,
        booking: widget.booking,
        attendeePartnerIds: attendeePartnerIds,
        appointmentTypeId: _selectedAppointmentTypeId!,
        staffId: _selectedStaffId!,
        status: _selectedStatus,
        start: _selectedStartDateTime!,
        end: _selectedEndDateTime!,
        meetingLink: videoLinkController.text,
        notes: notesController.text,
      );

      if (!mounted) return;

      CustomSnackbar.showSuccess(context, "Appointment updated successfully");

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      CustomSnackbar.showError(context, "Failed to update appointment: $e'");
    }
  }

  void _showValidationMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        forceMaterialTransparency: true,
        automaticallyImplyLeading: false,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedChevronLeft,
            strokeWidth: 2,
          ),
        ),
        title: const Text(
          'Edit Booking',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),

      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          _buildSummaryCard(),

          const SizedBox(height: 20),

          Consumer<AppointmentBookingProvider>(
            builder: (context, provider, child) {
              return SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: provider.isUpdatingAppointment
                      ? null
                      : _saveChanges,
                  style: ElevatedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: AppTheme.primaryColor,
                    disabledBackgroundColor: AppTheme.primaryColor.withOpacity(
                      0.6,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: provider.isUpdatingAppointment
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Save Changes',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

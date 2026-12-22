import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointment_type/models/unique_slot_model.dart';
import 'package:mobo_appointment_project/features/appointment_type/models/weekly_slot_model.dart';
import 'package:mobo_appointment_project/features/appointment_type/providers/appointment_type_provider.dart';
import 'package:mobo_appointment_project/features/appointment_type/screens/edit_appointment_type_screen.dart';
import 'package:mobo_appointment_project/features/appointment_type/services/appointment_type_service.dart';
import 'package:mobo_appointment_project/features/login/provider/auth_provider.dart';
import 'package:mobo_appointment_project/shared/widgets/snack_bar/custom_snack_bar.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class AppointmentTypeDetailScreen extends StatefulWidget {
  final int appointmentTypeId;

  const AppointmentTypeDetailScreen({
    super.key,
    required this.appointmentTypeId,
  });

  @override
  State<AppointmentTypeDetailScreen> createState() =>
      _AppointmentTypeDetailScreenState();
}

class _AppointmentTypeDetailScreenState
    extends State<AppointmentTypeDetailScreen> {
  bool _isLoading = true;

  Map<String, dynamic>? _record;
  List<UniqueSlotModel> _uniqueSlots = [];
  List<WeeklySlotModel> _weeklySlots = [];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDetails();
    });
  }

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

  Future<void> _loadDetails() async {
    final client = context.read<AuthProvider>().client;

    if (client == null) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      CustomSnackbar.showError(context, 'Unable to connect to the server.');
      return;
    }

    final provider = context.read<AppointmentTypeProvider>();

    try {
      await Future.wait([
        provider.fetchTimezones(client: client),
        provider.fetchAvailableStaff(client: client),
        provider.fetchAppointmentResources(client: client),
      ]);

      final record = await provider.fetchAppointmentTypeById(
        client: client,
        appointmentTypeId: widget.appointmentTypeId,
      );

      if (record == null) {
        throw Exception('Appointment type could not be found.');
      }

      final slotIds = _readIds(record['slot_ids']);

      final uniqueSlots = await provider.fetchUniqueSlots(
        client: client,
        slotIds: slotIds,
      );

      final weeklySlots = await provider.fetchWeeklySlots(
        client: client,
        slotIds: slotIds,
      );

      if (!mounted) return;

      setState(() {
        _record = record;
        _uniqueSlots = uniqueSlots;
        _weeklySlots = weeklySlots;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('APPOINTMENT TYPE DETAIL ERROR: $e');

      if (!mounted) return;

      setState(() => _isLoading = false);
      CustomSnackbar.showError(context, 'Unable to load appointment type: $e');
    }
  }

  String _timezoneLabel(String? value) {
    final timezones = context.read<AppointmentTypeProvider>().timezones;

    for (final timezone in timezones) {
      if (timezone['value'] == value) {
        return timezone['label'] ?? value ?? '-';
      }
    }

    return value ?? '-';
  }

  String _memberNames(dynamic value, List<Map<String, dynamic>> members) {
    final ids = _readIds(value);

    if (ids.isEmpty) return 'None assigned';

    final names = members
        .where((member) => ids.contains(member['id']))
        .map((member) => member['name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();

    return names.isEmpty ? 'None assigned' : names.join(', ');
  }

  String _formatDate(DateTime date) {
    return DateFormat('MMM dd, yyyy').format(date);
  }

  String _formatTime(DateTime date) {
    return DateFormat('hh:mm a').format(date);
  }

  String _displayValue(dynamic value) {
    if (value == null || value == false || value == '') return '-';
    return value.toString();
  }

  Widget _section(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 3)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusRow(String label, bool value) {
    return _detailRow(label, value ? 'Yes' : 'No');
  }

  Widget _slotCard(UniqueSlotModel slot, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(slot.start),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${_formatTime(slot.start)} - ${_formatTime(slot.end)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.access_time, size: 18, color: AppTheme.primaryColor),
        ],
      ),
    );
  }

  Widget _buildWeeklySlots() {
    if (_weeklySlots.isEmpty) {
      return const Text('No weekly slots configured');
    }

    final groupedSlots = <int, List<WeeklySlotModel>>{};

    for (final slot in _weeklySlots) {
      groupedSlots.putIfAbsent(slot.weekday, () => []);
      groupedSlots[slot.weekday]!.add(slot);
    }

    final weekdays = groupedSlots.keys.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: weekdays.map((weekday) {
        final slots = groupedSlots[weekday]!;

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                slots.first.dayName,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: slots.map((slot) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      slot.timeRange,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppointmentTypeProvider>();

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          forceMaterialTransparency: true,
          leading: IconButton(
            onPressed: () => context.pop(),
            icon: HugeIcon(icon: HugeIcons.strokeRoundedChevronLeft),
          ),
          title: const Text(
            'Appointment Type Details',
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

    if (_record == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Appointment Type Details')),
        body: const Center(child: Text('Appointment type not found.')),
      );
    }

    final record = _record!;

    final name = _displayValue(record['name']);
    final isFlexible = record['category_slot_scheduling'] == 'flexible';
    final message = record['message_confirmation'];

    final hasConfirmationMessage =
        message is String && message.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        forceMaterialTransparency: true,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: HugeIcon(icon: HugeIcons.strokeRoundedChevronLeft),
        ),
        title: const Text(
          'Appointment Type Details',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 20),
        ),
        actions: [
          IconButton(
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedPencilEdit02,
              size: 22,
              strokeWidth: 2,
              color: Colors.grey.shade500,
            ),
            onPressed: () async {
              debugPrint('LIST: Opening edit screen');

              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (context) => EditAppointmentTypeScreen(
                    appointmentTypeId: widget.appointmentTypeId,
                  ),
                ),
              );
              debugPrint('LIST: Edit screen returned: $result');

              debugPrint('LIST: Returned result = $result');

              if (result == true && context.mounted) {
                await context
                    .read<AppointmentTypeProvider>()
                    .fetchAppointmentTypes(
                      client: context.read<AuthProvider>().client!,
                    );
              }
            },
          ),
          // const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 5),
            child: IconButton(
              onPressed: () {},
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedEllipsisVertical,
                size: 22,
                strokeWidth: 2,
                color: Colors.grey.shade500,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadDetails,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _section('Basic Information', [
                  _detailRow('Name', name),
                  _detailRow(
                    'Duration',
                    '${_displayValue(record['appointment_duration'])} hours',
                  ),
                  _detailRow(
                    'Timezone',
                    _timezoneLabel(record['appointment_tz']?.toString()),
                  ),
                  _detailRow('Category', _displayValue(record['category'])),
                ]),

                _section('Scheduling', [
                  _detailRow(
                    'Schedule Based On',
                    record['schedule_based_on'] == 'users'
                        ? 'Staff'
                        : 'Resources',
                  ),
                  _detailRow(
                    'Assignment Method',
                    _displayValue(record['assignment_method']),
                  ),
                  _detailRow(
                    'Slot Scheduling',
                    isFlexible ? 'Flexible' : 'Weekly',
                  ),
                  _detailRow(
                    'Available Staff',
                    _memberNames(
                      record['staff_user_ids'],
                      provider.availableStaff,
                    ),
                  ),
                  _detailRow(
                    'Available Resources',
                    _memberNames(
                      record['resource_ids'],
                      provider.availableResources,
                    ),
                  ),
                ]),

                _section('Booking Settings', [
                  _detailRow(
                    'Scheduling Notice',
                    '${_displayValue(record['min_schedule_hours'])} hours',
                  ),
                  _detailRow(
                    'Cancellation Notice',
                    '${_displayValue(record['min_cancellation_hours'])} hours',
                  ),
                  _detailRow(
                    'Advance Booking',
                    '${_displayValue(record['max_schedule_days'])} days',
                  ),
                  _statusRow('Allow Guests', record['allow_guests'] == true),
                  _statusRow('Auto Confirm', record['auto_confirm'] == true),
                  _statusRow('Published', record['is_published'] == true),
                ]),

                _section('Available Slots', [
                  if (!isFlexible)
                    _buildWeeklySlots()
                  else if (_uniqueSlots.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Center(
                        child: Text(
                          'No custom slots available.',
                          style: TextStyle(
                            color: Theme.of(context).hintColor,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    )
                  else ...[
                    Text(
                      '${_uniqueSlots.length} available slots',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(
                      _uniqueSlots.length,
                      (index) => _slotCard(_uniqueSlots[index], index),
                    ),
                  ],
                ]),

                // _section('Available Slots', [
                //   if (_uniqueSlots.isEmpty)
                //     Padding(
                //       padding: const EdgeInsets.symmetric(vertical: 12),
                //       child: Center(
                //         child: Text(
                //           isFlexible
                //               ? 'No custom slots available.'
                //               : 'Weekly availability is configured separately.',
                //           style: TextStyle(
                //             color: Theme.of(context).hintColor,
                //             fontSize: 13,
                //           ),
                //           textAlign: TextAlign.center,
                //         ),
                //       ),
                //     )
                //   else ...[
                //     Text(
                //       '${_uniqueSlots.length} available slots',
                //       style: TextStyle(
                //         fontSize: 12,
                //         color: Theme.of(context).hintColor,
                //       ),
                //     ),
                //     const SizedBox(height: 12),
                //     ...List.generate(
                //       _uniqueSlots.length,
                //       (index) => _slotCard(_uniqueSlots[index], index),
                //     ),
                //   ],
                // ]),
                _section('Confirmation Message', [
                  Text(
                    hasConfirmationMessage
                        ? message.trim()
                        : 'No confirmation message',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey,
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

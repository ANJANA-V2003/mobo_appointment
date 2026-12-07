import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:mobo_appointment_project/core/routing/app_routes.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_booking_model.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_filter_model.dart';
import 'package:mobo_appointment_project/features/appointments/providers/appointment_booking_provider.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/appointment_card.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/appointment_day_header.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/appointment_filter_sheet.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/appointment_search_bar.dart';
import 'package:mobo_appointment_project/features/login/provider/auth_provider.dart';
import 'package:provider/provider.dart';

class AppointmentScreen extends StatefulWidget {
  const AppointmentScreen({super.key});

  @override
  State<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends State<AppointmentScreen> {
  final TextEditingController searchController = TextEditingController();
  String _selectedStaffFilter = 'mine';
  AppointmentFilterModel _filters = const AppointmentFilterModel();
  Map<String, int> _groupCounts = {};
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBookings();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;

    if (position.pixels >= position.maxScrollExtent - 200) {
      final provider = context.read<AppointmentBookingProvider>();

      if (provider.hasMore && !provider.isLoadingMore && !provider.isLoading) {
        _loadMoreBookings();
      }
    }
  }

  Future<void> _loadBookings() async {
    final authProvider = context.read<AuthProvider>();
    final client = authProvider.client;
    final userId = authProvider.userId;

    if (client == null || userId == null) return;

    final bookingProvider = context.read<AppointmentBookingProvider>();

    final today = DateTime.now();

    // Use the selected dates if available.
    // Otherwise, load today's appointments.
    final startDate =
        _filters.startDate ?? DateTime(today.year, today.month, today.day);

    final endDate = _filters.endDate ?? startDate;
    String? groupByField;

    switch (_filters.groupBy) {
      case AppointmentGroupBy.status:
        groupByField = 'appointment_status';
        break;

      case AppointmentGroupBy.type:
        groupByField = 'appointment_type_id';
        break;

      case AppointmentGroupBy.staff:
        groupByField = 'user_id';
        break;

      case AppointmentGroupBy.day:
        groupByField = 'start:day';
        break;

      case AppointmentGroupBy.none:
        groupByField = null;
        break;
    }

    await bookingProvider.fetchBookings(
      client: client,
      startDate: startDate,
      endDate: endDate,
      staffId: userId,
      groupByField: groupByField,
      statuses: _filters.statuses,
      isManager: _selectedStaffFilter == 'all',
    );
  }

  Future<void> _loadMoreBookings() async {
    final authProvider = context.read<AuthProvider>();
    final client = authProvider.client;
    final userId = authProvider.userId;

    if (client == null || userId == null) return;

    final bookingProvider = context.read<AppointmentBookingProvider>();

    final today = DateTime.now();

    final startDate =
        _filters.startDate ?? DateTime(today.year, today.month, today.day);

    final endDate = _filters.endDate ?? startDate;

    String? groupByField;

    switch (_filters.groupBy) {
      case AppointmentGroupBy.status:
        groupByField = 'appointment_status';
        break;

      case AppointmentGroupBy.type:
        groupByField = 'appointment_type_id';
        break;

      case AppointmentGroupBy.staff:
        groupByField = 'user_id';
        break;

      case AppointmentGroupBy.day:
        groupByField = 'start:day';
        break;

      case AppointmentGroupBy.none:
        groupByField = null;
        break;
    }

    await bookingProvider.fetchBookings(
      client: client,
      startDate: startDate,
      endDate: endDate,
      staffId: userId,
      groupByField: groupByField,
      statuses: _filters.statuses,
      isManager: _selectedStaffFilter == 'all',
      loadMore: true,
    );

    if (!mounted) return;

    // Check whether another page is needed to fill the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onScroll();
    });
  }

  String _formatTime(DateTime? dateTime) {
    if (dateTime == null) return '';

    final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;

    final minute = dateTime.minute.toString().padLeft(2, '0');

    final period = dateTime.hour >= 12 ? 'pm' : 'am';

    return '$hour:$minute $period';
  }

  // changed
  String? get groupByField {
    switch (_filters.groupBy) {
      case AppointmentGroupBy.status:
        return 'appointment_status';

      case AppointmentGroupBy.type:
        return 'appointment_type_id';

      case AppointmentGroupBy.staff:
        return 'user_id';

      case AppointmentGroupBy.day:
        return 'start:day';

      default:
        return null;
    }
  }

  Map<String, List<AppointmentBookingModel>> _groupBookings(
    List<AppointmentBookingModel> bookings,
    List<List<dynamic>> odooGroups,
  ) {
    _groupCounts.clear();
    final Map<String, List<AppointmentBookingModel>> grouped = {};

    for (final group in odooGroups) {
      if (group.isEmpty) continue;

      final groupValue = group[0];
      final List<AppointmentBookingModel> matchingBookings = [];

      switch (_filters.groupBy) {
        case AppointmentGroupBy.none:
          matchingBookings.addAll(bookings);
          break;

        case AppointmentGroupBy.status:
          matchingBookings.addAll(
            bookings.where(
              (booking) => booking.status == groupValue.toString(),
            ),
          );
          break;

        case AppointmentGroupBy.type:
          final typeId = int.tryParse(groupValue.toString());

          matchingBookings.addAll(
            bookings.where((booking) => booking.appointmentTypeId == typeId),
          );
          break;

        case AppointmentGroupBy.staff:
          final staffId = int.tryParse(groupValue.toString());

          matchingBookings.addAll(
            bookings.where((booking) => booking.staffId == staffId),
          );
          break;

        case AppointmentGroupBy.day:
          final groupDate = DateTime.tryParse(groupValue.toString());

          if (groupDate == null) continue;

          matchingBookings.addAll(
            bookings.where((booking) {
              final bookingDate = booking.startDateTime;

              return bookingDate != null &&
                  bookingDate.year == groupDate.year &&
                  bookingDate.month == groupDate.month &&
                  bookingDate.day == groupDate.day;
            }),
          );
          break;
      }

      if (matchingBookings.isEmpty) continue;

      // Get a readable group name
      String groupName;

      switch (_filters.groupBy) {
        case AppointmentGroupBy.status:
          groupName = matchingBookings.first.displayStatus;
          break;

        case AppointmentGroupBy.type:
          groupName = matchingBookings.first.appointmentTypeName;
          break;

        case AppointmentGroupBy.staff:
          groupName = matchingBookings.first.staffName;
          break;

        case AppointmentGroupBy.day:
          final date = DateTime.parse(groupValue.toString());

          groupName =
              '${date.day.toString().padLeft(2, '0')}/'
              '${date.month.toString().padLeft(2, '0')}/'
              '${date.year}';
          break;

        case AppointmentGroupBy.none:
          groupName = 'All Appointments';
          break;
      }

      grouped[groupName] = matchingBookings;

      _groupCounts[groupName] = int.tryParse(group[1].toString()) ?? 0;

      debugPrint(
        'Group: $groupName | '
        'Odoo Count: ${group[1]} | '
        'Matched Cards: ${matchingBookings.length}',
      );
    }

    return grouped;
  }

  List<String> _getSortedGroupNames(
    Map<String, List<AppointmentBookingModel>> grouped,
  ) {
    return grouped.keys.toList();
  }

  List<AppointmentFilterOption> _getOptions(
    List<AppointmentBookingModel> bookings,
    int? Function(AppointmentBookingModel) getId,
    String Function(AppointmentBookingModel) getName,
  ) {
    final options = <int, String>{};

    for (final booking in bookings) {
      final id = getId(booking);
      if (id != null) {
        options[id] = getName(booking);
      }
    }

    return options.entries
        .map((e) => AppointmentFilterOption(id: e.key, name: e.value))
        .toList();
  }

  void openAppointmentFilters(BuildContext context) {
    final bookings = context.read<AppointmentBookingProvider>().bookings;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return AppointmentFilterSheet(
          initialFilters: _filters,
          initialStaffFilter: _selectedStaffFilter,

          types: _getOptions(
            bookings,
            (b) => b.appointmentTypeId,
            (b) => b.appointmentTypeName,
          ),

          staff: _getOptions(bookings, (b) => b.staffId, (b) => b.staffName),

          resources: _getOptions(
            bookings,
            (b) => b.resourceId,
            (b) => b.resourceName,
          ),

          onApply: (filters, staffFilter) {
            debugPrint('Received filters: ${filters.statuses}');
            setState(() {
              _filters = filters;
              _selectedStaffFilter = staffFilter;
            });
            _loadBookings();
          },
        );
      },
    );
  }

  List<AppointmentBookingModel> _filterBookings(
    List<AppointmentBookingModel> bookings,
  ) {
    final query = searchController.text.trim().toLowerCase();

    return bookings.where((booking) {
      if (query.isNotEmpty) {
        final matchesSearch =
            booking.customerName.toLowerCase().contains(query) ||
            booking.customerPhone.toLowerCase().contains(query) ||
            booking.customerEmail.toLowerCase().contains(query);
        if (!matchesSearch) return false;
      }

      if (_filters.typeIds.isNotEmpty &&
          !_filters.typeIds.contains(booking.appointmentTypeId)) {
        return false;
      }

      if (_filters.staffIds.isNotEmpty &&
          !_filters.staffIds.contains(booking.staffId)) {
        return false;
      }

      if (_filters.resourceIds.isNotEmpty &&
          !_filters.resourceIds.contains(booking.resourceId)) {
        return false;
      }

      if (_filters.statuses.isNotEmpty &&
          !_filters.statuses.contains(booking.status)) {
        return false;
      }

      final appointmentDate = booking.startDateTime;

      if (_filters.startDate != null || _filters.endDate != null) {
        if (appointmentDate == null) return false;

        final date = DateTime(
          appointmentDate.year,
          appointmentDate.month,
          appointmentDate.day,
        );

        if (_filters.startDate != null) {
          final start = DateTime(
            _filters.startDate!.year,
            _filters.startDate!.month,
            _filters.startDate!.day,
          );

          if (date.isBefore(start)) return false;
        }

        if (_filters.endDate != null) {
          final end = DateTime(
            _filters.endDate!.year,
            _filters.endDate!.month,
            _filters.endDate!.day,
          );

          if (date.isAfter(end)) return false;
        }
      }

      return true;
    }).toList();
  }

  int _getActiveFilterCount() {
    var count = 0;

    // Status filter
    if (_filters.statuses.isNotEmpty) count++;

    // Date range: count as one filter if either date is selected
    if (_filters.startDate != null || _filters.endDate != null) count++;

    // Staff scope: count only when not using the default "All Staff"
    if (_selectedStaffFilter != 'mine') count++;

    return count;
  }

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<AppointmentBookingProvider>();
    final bookings = bookingProvider.bookings;
    final filteredBookings = _filterBookings(bookings);

    final groupedBookings = _groupBookings(
      filteredBookings,
      bookingProvider.groups,
    );

    final groupNames = _getSortedGroupNames(groupedBookings);

    return RefreshIndicator(
      // color: AppTheme.primaryColor,
      onRefresh: _loadBookings,
      child: Scaffold(
        appBar: AppBar(
          forceMaterialTransparency: true,
          title: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Row(
              children: [
                Text(
                  "Appointments",
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
        body: Column(
          children: [
            SizedBox(height: 15),
            AppointmentSearchBar(
              controller: searchController,
              onChanged: (value) {
                setState(() {});
              },
              onFilterTap: () => openAppointmentFilters(this.context),
            ),

            SizedBox(height: 15),
            Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 15),
                  child: _getActiveFilterCount() < 1
                      ? Text(
                          'No filters applied',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF6B7280),
                          ),
                        )
                      : Container(
                          height: 25,
                          width: 60,
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              '${_getActiveFilterCount()} active',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                ),

                if (_filters.groupBy != AppointmentGroupBy.none) ...[
                  const SizedBox(width: 5),
                  Container(
                    height: 25,
                    width: 80,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedLayer,
                          color: Colors.white,
                          size: 15,
                        ),
                        SizedBox(width: 3),
                        Text(
                          '${_filters.groupBy.label}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(right: 15),
                  child: Container(
                    height: 25,
                    width: 45,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.grey.shade200,
                    ),
                    child: Center(
                      child: Text(
                        '${bookingProvider.currentPage} / ${bookingProvider.totalPages}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 5),

            bookingProvider.isLoading
                ? const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFC03355),
                      ),
                    ),
                  )
                : filteredBookings.isEmpty
                ? Expanded(
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(
                        width: double.infinity,
                        child: Padding(
                          padding: const EdgeInsets.all(30),
                          child: Center(
                            child: Text(
                              searchController.text.isNotEmpty
                                  ? 'No matching appointments found'
                                  : 'No appointments found',
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                : _filters.groupBy == AppointmentGroupBy.none
                ? Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      physics: AlwaysScrollableScrollPhysics(),
                      child: Column(
                        children: filteredBookings.map((booking) {
                          return AppointmentCard(
                            onTap: () => context.pushNamed(
                              AppRoutes.bookingDetail,
                              extra: booking,
                            ),
                            clientName: booking.customerName,
                            clientEmail: booking.customerEmail,
                            clientPhone: booking.customerPhone,
                            appointmentTime:
                                '${_formatTime(booking.startDateTime)} - '
                                '${_formatTime(booking.endDateTime)}',
                            serviceName: booking.appointmentTypeName,
                            status: booking.displayStatus,
                          );
                        }).toList(),
                      ),
                    ),
                  )
                : Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      physics: AlwaysScrollableScrollPhysics(),
                      child: Column(
                        children: [
                          ...groupNames.map((groupName) {
                            final groupItems = groupedBookings[groupName]!;

                            // Check whether this date group represents today.
                            bool isToday = false;

                            if (_filters.groupBy == AppointmentGroupBy.day) {
                              final today = DateTime.now();

                              final todayLabel =
                                  '${today.day.toString().padLeft(2, '0')}/'
                                  '${today.month.toString().padLeft(2, '0')}/'
                                  '${today.year}';

                              isToday = groupName == todayLabel;
                            }

                            return Column(
                              children: [
                                AppointmentDayHeader(
                                  title: isToday ? 'Today' : groupName,
                                  appointmentSummary:
                                      '${_groupCounts[groupName] ?? groupItems.length} Appointments',
                                  isToday: isToday,
                                ),

                                const SizedBox(height: 20),

                                ...groupItems.map(
                                  (booking) => AppointmentCard(
                                    onTap: () => context.pushNamed(
                                      AppRoutes.bookingDetail,
                                      extra: booking,
                                    ),
                                    clientName: booking.customerName,
                                    clientEmail: booking.customerEmail,
                                    clientPhone: booking.customerPhone,
                                    appointmentTime:
                                        '${_formatTime(booking.startDateTime)} - '
                                        '${_formatTime(booking.endDateTime)}',
                                    serviceName: booking.appointmentTypeName,
                                    status: booking.displayStatus,
                                  ),
                                ),

                                const SizedBox(height: 15),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
            if (bookingProvider.isLoadingMore)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFFC03355)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

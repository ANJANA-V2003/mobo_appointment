import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:mobo_appointment_project/core/routing/app_routes.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointments/create_booking/screen/new_booking_screen.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_booking_model.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_filter_model.dart';
import 'package:mobo_appointment_project/features/appointments/providers/appointment_booking_provider.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/appointment_filter_sheet.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/appointment_search_bar.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/appointment_view_toggle.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/server_error_widget.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/views/appointment_calendar_view.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/views/appointment_list_view.dart';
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
  int _currentDisplayPage = 0;
  int _calendarDayBookingCount = 0;
  DateTime? _calendarMonth;

  bool isList = true;

  static const int _displayPageSize = 5;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBookings();
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadBookings({DateTime? calendarMonth}) async {
    setState(() {
      _currentDisplayPage = 0;
      _calendarDayBookingCount = 0;
    });
    final authProvider = context.read<AuthProvider>();
    final client = authProvider.client;
    final userId = authProvider.userId;

    if (client == null || userId == null) return;

    final bookingProvider = context.read<AppointmentBookingProvider>();

    final today = DateTime.now();

    final monthToLoad = calendarMonth ?? _calendarMonth ?? today;

    final startDate = isList
        ? (_filters.startDate ?? DateTime(today.year, today.month, today.day))
        : DateTime(monthToLoad.year, monthToLoad.month, 1);

    final endDate = isList
        ? (_filters.endDate ?? startDate)
        : DateTime(monthToLoad.year, monthToLoad.month + 1, 0);

    // final today = DateTime.now();
    //
    // final startDate = isList
    //     ? (_filters.startDate ?? DateTime(today.year, today.month, today.day))
    //     : DateTime(today.year, today.month, 1);
    //
    // final endDate = isList
    //     ? (_filters.endDate ?? startDate)
    //     : DateTime(today.year, today.month + 1, 0);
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
      fetchAll: !isList,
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

      // debugPrint(
      //   'Group: $groupName | '
      //   'Odoo Count: ${group[1]} | '
      //   'Matched Cards: ${matchingBookings.length}',
      // );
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
              _currentDisplayPage = 0;
            });
            _loadBookings();
          },
        );
      },
    );
  }

  List<AppointmentBookingModel> _filterBookings(
    List<AppointmentBookingModel> bookings, {
    bool applyDateRange = true,
  }) {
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

      if (applyDateRange &&
          (_filters.startDate != null || _filters.endDate != null)) {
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

    // Staff scope: count only when not using the default "My own"
    if (_selectedStaffFilter != 'mine') count++;

    return count;
  }

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<AppointmentBookingProvider>();
    // final bookings = bookingProvider.bookings;
    final filteredBookings = _filterBookings(
      bookingProvider.bookings,
      applyDateRange: isList,
    );
    // final filteredBookings = _filterBookings(bookings);
    final visibleBookings = filteredBookings
        .skip(_currentDisplayPage * _displayPageSize)
        .take(_displayPageSize)
        .toList();

    final totalPageCount = isList
        ? bookingProvider.totalEventCount
        : _calendarDayBookingCount;

    final currentPageItemCount = isList
        ? visibleBookings.length
        : (_calendarDayBookingCount - (_currentDisplayPage * _displayPageSize))
              .clamp(0, _displayPageSize);

    final hasNextPage =
        _currentDisplayPage + 1 < (totalPageCount / _displayPageSize).ceil();

    final groupedBookings = _groupBookings(
      visibleBookings, //filteredBookings
      bookingProvider.groups,
    );

    final groupNames = _getSortedGroupNames(groupedBookings);

    return RefreshIndicator(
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
                setState(() {
                  _currentDisplayPage = 0;
                });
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
                  child: Row(
                    // mainAxisSize: MainAxisSize.min,
                    children: [
                      AppointmentViewToggle(
                        isList: isList,
                        onChanged: (value) async {
                          setState(() {
                            isList = value;
                            _currentDisplayPage = 0;
                          });

                          await _loadBookings();
                        },
                      ),
                      SizedBox(width: 7),

                      // Existing page indicator
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(13),
                          color: Colors.grey.shade200,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(6.0),
                          child: Center(
                            child: Text(
                              currentPageItemCount == 0
                                  ? '0/$totalPageCount'
                                  : '${_currentDisplayPage * _displayPageSize + 1}-'
                                        '${_currentDisplayPage * _displayPageSize + currentPageItemCount}'
                                        '/$totalPageCount',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Previous page
                      GestureDetector(
                        onTap: _currentDisplayPage > 0
                            ? () {
                                setState(() {
                                  _currentDisplayPage--;
                                });
                              }
                            : null,
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedChevronLeft,
                        ),
                      ),

                      // Next page
                      GestureDetector(
                        onTap: hasNextPage
                            ? () async {
                                if (isList) {
                                  final nextStartIndex =
                                      (_currentDisplayPage + 1) *
                                      _displayPageSize;

                                  if (nextStartIndex >=
                                          bookingProvider.bookings.length &&
                                      bookingProvider.hasMore) {
                                    await _loadMoreBookings();
                                  }

                                  if (nextStartIndex <
                                          bookingProvider.bookings.length &&
                                      mounted) {
                                    setState(() {
                                      _currentDisplayPage++;
                                    });
                                  }
                                } else {
                                  setState(() {
                                    _currentDisplayPage++;
                                  });
                                }
                              }
                            : null,
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedChevronRight,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            SizedBox(height: 5),

            bookingProvider.isLoading
                ? Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        LoadingAnimationWidget.staggeredDotsWave(
                          color: Color(0xFFC03355),
                          size: 50,
                        ),
                      ],
                    ),
                  )
                : bookingProvider.errorMessage != null
                ? Expanded(
                    child: ServerErrorWidget(
                      isLoading: bookingProvider.isLoading,
                      onRetry: () async {
                        _loadBookings();
                      },
                    ),
                  )
                : isList
                ? Expanded(
                    child: AppointmentListView(
                      bookings: _filters.groupBy == AppointmentGroupBy.none
                          ? visibleBookings
                          : filteredBookings,
                      groupedBookings: groupedBookings,
                      groupNames: groupNames,
                      groupCounts: _groupCounts,
                      groupBy: _filters.groupBy,
                      scrollController: _scrollController,
                      searchText: searchController.text,
                      formatTime: _formatTime,
                      onBookingTap: (booking) {
                        context.pushNamed(
                          AppRoutes.bookingDetail,
                          extra: {
                            'booking': booking,
                            'onStatusUpdated': _loadBookings,
                          },
                        );
                      },
                    ),
                  )
                : Expanded(
                    child: AppointmentCalendarView(
                      bookings: filteredBookings,
                      formatTime: _formatTime,
                      onBookingTap: (booking) {
                        context.pushNamed(
                          AppRoutes.bookingDetail,
                          extra: {
                            'booking': booking,
                            'onStatusUpdated': _loadBookings,
                          },
                        );
                      },
                      onMonthChanged: (DateTime value) async {
                        setState(() {
                          _calendarMonth = value;
                          _currentDisplayPage = 0;
                          _calendarDayBookingCount = 0;
                        });

                        await _loadBookings(calendarMonth: value);
                      },
                      currentPage: _currentDisplayPage,
                      pageSize: _displayPageSize,
                      onSelectedDateChanged: (count) {
                        setState(() {
                          _calendarDayBookingCount = count;
                          _currentDisplayPage = 0;
                        });
                      },
                      currentMonth: _calendarMonth ?? DateTime.now(),
                    ),
                  ),
            if (bookingProvider.isLoadingMore)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: LoadingAnimationWidget.staggeredDotsWave(
                    color: Color(0xFFC03355),
                    size: 50,
                  ),
                ),
              ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: AppTheme.primaryColor,
          child: HugeIcon(
            icon: HugeIcons.strokeRoundedAdd01,
            color: Colors.white,
            strokeWidth: 2,
          ),
          onPressed: () async {
            final result = await showDialog<bool>(
              context: context,
              builder: (context) => const NewBookingScreen(),
            );

            if (result == true && mounted) {
              _loadBookings();
            }
          },
        ),
      ),
    );
  }
}

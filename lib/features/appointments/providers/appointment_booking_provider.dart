import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/features/appointments/services/booking_services/appointment_booking_service.dart';
import 'package:odoo_rpc/odoo_rpc.dart';

import '../models/appointment_booking_model.dart';

class AppointmentBookingProvider extends ChangeNotifier {
  final AppointmentBookingService _service = AppointmentBookingService();

  List<AppointmentBookingModel> _bookings = [];

  List<List<dynamic>> _groups = [];

  List<List<dynamic>> get groups => _groups;

  bool _isLoading = false;
  String? _errorMessage;

  List<AppointmentBookingModel> get bookings => _bookings;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;
  //pagination variables

  static const int _pageSize = 10;

  int _offset = 0;

  int _totalEventCount = 0;
  int get totalEventCount => _totalEventCount;

  bool _hasMore = true;
  bool _isLoadingMore = false;

  bool get hasMore => _hasMore;
  bool get isLoadingMore => _isLoadingMore;

  List<Map<String, dynamic>> _chatterMessages = [];
  bool _isLoadingChatter = false;
  String? _chatterErrorMessage;

  List<Map<String, dynamic>> get chatterMessages => _chatterMessages;
  bool get isLoadingChatter => _isLoadingChatter;
  String? get chatterErrorMessage => _chatterErrorMessage;

  // customer fetching variables

  List<Map<String, dynamic>> _customers = [];
  bool _isLoadingCustomers = false;
  String? _customerError;

  List<Map<String, dynamic>> get customers => _customers;
  bool get isLoadingCustomers => _isLoadingCustomers;
  String? get customerError => _customerError;
  //

  // Appointment type fetching
  List<Map<String, dynamic>> _appointmentTypes = [];
  bool _isLoadingAppointmentTypes = false;

  List<Map<String, dynamic>> get appointmentTypes => _appointmentTypes;
  bool get isLoadingAppointmentTypes => _isLoadingAppointmentTypes;

  List<Map<String, dynamic>> _attendees = [];
  bool _isLoadingAttendees = false;

  List<Map<String, dynamic>> get attendees => _attendees;
  bool get isLoadingAttendees => _isLoadingAttendees;

  List<Map<String, dynamic>> _staffUsers = [];
  bool _isLoadingStaffUsers = false;

  List<Map<String, dynamic>> get staffUsers => _staffUsers;
  bool get isLoadingStaffUsers => _isLoadingStaffUsers;

  //server side search variables

  List<Map<String, dynamic>> _attendeeSearchResults = [];
  bool _isSearchingAttendees = false;

  List<Map<String, dynamic>> get attendeeSearchResults =>
      _attendeeSearchResults;

  bool get isSearchingAttendees => _isSearchingAttendees;


  bool _isUpdatingAppointment = false;

  bool get isUpdatingAppointment => _isUpdatingAppointment;


  // for multi selection
  bool _isSelectionMode = false;
  final Set<int> _selectedBookingIds = {};

  bool get isSelectionMode => _isSelectionMode;
  Set<int> get selectedBookingIds => _selectedBookingIds;

  int get selectedCount => _selectedBookingIds.length;

  // Start selection and select the first appointment
  void startSelection(int bookingId) {
    _isSelectionMode = true;
    _selectedBookingIds.add(bookingId);
    notifyListeners();
  }

  // Toggle appointment selection
  void toggleBookingSelection(int bookingId) {
    if (!_isSelectionMode) {
      _isSelectionMode = true;
    }

    if (_selectedBookingIds.contains(bookingId)) {
      _selectedBookingIds.remove(bookingId);
    } else {
      _selectedBookingIds.add(bookingId);
    }

    notifyListeners();
  }

  // Select all currently displayed appointments
  void selectAllBookings(List<AppointmentBookingModel> bookings) {
    _isSelectionMode = true;
    _selectedBookingIds.addAll(bookings.map((booking) => booking.id));
    notifyListeners();
  }

  // Clear selection but remain in selection mode
  void clearSelection() {
    _selectedBookingIds.clear();
    notifyListeners();
  }

  // Exit selection mode
  void exitSelectionMode() {
    _selectedBookingIds.clear();
    _isSelectionMode = false;
    notifyListeners();
  }

  Future<int> bulkReassignBookings({
    required OdooClient client,
    required int newStaffId,
    required int newStaffPartnerId,
    required String newStaffName,
  }) async {
    if (_selectedBookingIds.isEmpty) return 0;

    final selectedBookings = _bookings
        .where((booking) => _selectedBookingIds.contains(booking.id))
        .toList();

    if (selectedBookings.length != _selectedBookingIds.length) {
      throw Exception('Some selected appointments are no longer available.');
    }

    if (selectedBookings.any((booking) => booking.status == 'cancelled')) {
      throw Exception('Cancelled appointments cannot be reassigned.');
    }

    if (selectedBookings.any(
      (booking) =>
          booking.bookingLines.isEmpty || booking.appointmentTypeId == null,
    )) {
      throw Exception('Some selected appointments cannot be reassigned.');
    }

    final appointmentTypeIds = selectedBookings
        .map((booking) => booking.appointmentTypeId!)
        .toSet();

    for (final typeId in appointmentTypeIds) {
      final availableStaff = await _service.fetchStaffUsersForAppointmentType(
        client: client,
        appointmentTypeId: typeId,
      );

      if (!availableStaff.any((staff) => staff['id'] == newStaffId)) {
        throw Exception(
          '$newStaffName is not assigned to all selected appointment types.',
        );
      }
    }

    // 1. Get calendar event IDs.
    final eventIds = selectedBookings
        .map((booking) => booking.calendarEventId)
        .whereType<int>()
        .toSet()
        .toList();

    if (eventIds.length != selectedBookings.length) {
      throw Exception('Some appointments have no calendar event.');
    }

// 2. Read the actual calendar event attendees and assigned users.
    final events = await client.callKw({
      'model': 'calendar.event',
      'method': 'read',
      'args': [eventIds],
      'kwargs': {
        'fields': ['id', 'user_id', 'partner_ids'],
      },
    });

    final eventMap = {
      for (final event in events)
        event['id'] as int: event,
    };

// 3. Collect previous staff IDs from both sources.
    final previousStaffIds = <int>{
      ...selectedBookings.map((booking) => booking.staffId).whereType<int>(),
      ...events
          .map((event) {
        final user = event['user_id'];
        return user is List && user.isNotEmpty
            ? user[0] as int
            : null;
      })
          .whereType<int>(),
    };

// 4. Fetch partner IDs for previous staff.
    final oldStaffRecords = await client.callKw({
      'model': 'res.users',
      'method': 'read',
      'args': [previousStaffIds.toList()],
      'kwargs': {
        'fields': ['id', 'partner_id'],
      },
    });

    final oldPartnerIds = <int>{};

    for (final staff in oldStaffRecords) {
      final partner = staff['partner_id'];

      if (partner is List && partner.isNotEmpty) {
        oldPartnerIds.add(partner[0] as int);
      }
    }

// 5. Update each calendar event.
    for (final booking in selectedBookings) {
      final eventId = booking.calendarEventId!;
      final event = eventMap[eventId];

      if (event == null) {
        throw Exception('Calendar event $eventId not found.');
      }

      final existingPartners =
      List<int>.from(event['partner_ids'] ?? []);

      // Remove previous staff partners but preserve customers/other attendees.
      final updatedPartners = existingPartners
          .where((id) => !oldPartnerIds.contains(id))
          .toSet()
          .toList();

      // Add the newly assigned staff partner.
      updatedPartners.add(newStaffPartnerId);

      await client.callKw({
        'model': 'calendar.event',
        'method': 'write',
        'args': [
          [eventId],
          {
            'user_id': newStaffId,
            'partner_ids': [
              [6, 0, updatedPartners]
            ],
          },
        ],
        'kwargs': {},
      });
    }

// 6. Update appointment booking lines.
    final bookingLineIds = selectedBookings
        .map((booking) => booking.id)
        .toList();

    await client.callKw({
      'model': 'appointment.booking.line',
      'method': 'write',
      'args': [
        bookingLineIds,
        {
          'appointment_user_id': newStaffId,
        },
      ],
      'kwargs': {},
    });

    final verify = await client.callKw({
      'model': 'calendar.event',
      'method': 'read',
      'args': [eventIds],
      'kwargs': {
        'fields': ['user_id', 'partner_ids'],
      },
    });

    // debugPrint('After reassignment: $verify');

    _bookings = _bookings.map((booking) {
      if (_selectedBookingIds.contains(booking.id)) {
        return booking.copyWith(staffId: newStaffId, staffName: newStaffName);
      }
      return booking;
    }).toList();

    final reassignedCount = bookingLineIds.length;
    exitSelectionMode();

    return reassignedCount;
  }

  Future<int> bulkCancelBookings({required OdooClient client}) async {
    if (_selectedBookingIds.isEmpty) return 0;

    // Get selected appointments.
    final selectedBookings = _bookings
        .where((booking) => _selectedBookingIds.contains(booking.id))
        .toList();

    // Get unique calendar event IDs.
    final eventIds = selectedBookings
        .where((booking) => booking.status != 'cancelled')
        .map((booking) => booking.calendarEventId)
        .whereType<int>()
        .toSet()
        .toList();

    if (eventIds.isEmpty) {
      throw Exception('No valid appointments available to cancel.');
    }

    // Cancel calendar events in Odoo.
    await client.callKw({
      'model': 'calendar.event',
      'method': 'write',
      'args': [
        eventIds,
        {'appointment_status': 'cancelled'},
      ],
      'kwargs': {},
    });

    // Update local booking statuses.
    _bookings = _bookings.map((booking) {
      if (_selectedBookingIds.contains(booking.id) &&
          booking.status != 'cancelled') {
        return booking.copyWith(status: 'cancelled');
      }

      return booking;
    }).toList();

    final cancelledCount = eventIds.length;

    exitSelectionMode();

    return cancelledCount;
  }


  Future<void> fetchBookings({
    required OdooClient client,
    required DateTime startDate,
    required DateTime endDate,
    Set<String> statuses = const {},
    int? staffId,
    bool isManager = false,
    String? groupByField,
    bool loadMore = false,
    bool fetchAll = false,
  }) async {
    if (loadMore) {
      if (_isLoadingMore || !_hasMore) return;

      _isLoadingMore = true;
    } else {
      _isLoading = true;
      _offset = 0;
      _hasMore = true;
      _errorMessage = null;
    }

    notifyListeners();

    try {
      // changes

      if (!loadMore) {
        _totalEventCount = await _service.fetchCalendarEventCount(
          client: client,
          startDate: startDate,
          endDate: endDate,
          statuses: statuses,
        );
      }
      //  Fetch grouping results
      if (!loadMore) {
        if (groupByField != null) {
          _groups = await _service.fetchCalendarEventGroups(
            client: client,
            startDate: startDate,
            endDate: endDate,
            statuses: statuses,
            groupByField: groupByField,
          );
        } else {
          _groups = [];
        }
      }

      final events = await _service.fetchCalendarEvents(
        client: client,
        startDate: startDate,
        endDate: endDate,
        statuses: statuses,
        limit: fetchAll ? null : _pageSize,
        offset: fetchAll ? 0 : _offset,
      );

      if (!fetchAll) {
        if (events.length < _pageSize) {
          _hasMore = false;
        }

        _offset += events.length;
      }

      // No matching calendar events
      if (events.isEmpty) {
        if (!loadMore) {
          _bookings = [];
        }
        return;
      }

      //  Extract calendar event IDs
      final eventIds = events.map((event) => event['id'] as int).toList();

      //  Fetch associated booking lines
      final bookingLines = await _service.fetchBookingLines(
        client: client,
        eventIds: eventIds,
        staffId: staffId,
        isManager: isManager,
      );

      final attendees = await _service.fetchAttendees(
        client: client,
        eventIds: eventIds,
      );

      final intakeAnswers = await _service.fetchIntakeAnswers(
        client: client,
        eventIds: eventIds,
      );

      final attendeesByEventId = <int, List<Map<String, dynamic>>>{};
      for (final attendee in attendees) {
        final eventId = _many2oneId(attendee['event_id']);
        if (eventId != null) {
          attendeesByEventId.putIfAbsent(eventId, () => []).add(attendee);
        }
      }

      final intakeAnswersByEventId = <int, List<Map<String, dynamic>>>{};
      for (final answer in intakeAnswers) {
        final eventId = _many2oneId(answer['calendar_event_id']);
        if (eventId != null) {
          intakeAnswersByEventId.putIfAbsent(eventId, () => []).add(answer);
        }
      }

      final bookingLinesByEventId = <int, List<Map<String, dynamic>>>{};
      for (final line in bookingLines) {
        final eventId = _many2oneId(line['calendar_event_id']);
        if (eventId != null) {
          bookingLinesByEventId.putIfAbsent(eventId, () => []).add(line);
        }
      }

      //  Create calendar event lookup map
      final eventMap = {for (final event in events) event['id'] as int: event};

      //  Collect customer partner IDs
      final partnerIds = <int>{};

      for (final event in events) {
        final partners = event['partner_ids'];

        if (partners is List) {
          partnerIds.addAll(partners.whereType<int>());
        }
      }

      //  Fetch customer details
      final partners = await _service.fetchPartners(
        client: client,
        partnerIds: partnerIds.toList(),
      );

      final partnerMap = {
        for (final partner in partners) partner['id'] as int: partner,
      };

      //  Convert data into booking models
      final newBookings = bookingLines.map((booking) {
        final eventId = _many2oneId(booking['calendar_event_id']);
        final event = eventMap[eventId];
        // debugPrint(
        //   'Event ID: $eventId | Access Token: ${event?['access_token']}',
        // );

        final eventPartnerIds = event?['partner_ids'] as List? ?? [];

        final customerId = eventPartnerIds.isNotEmpty
            ? eventPartnerIds.first as int
            : null;

        final customer = customerId != null ? partnerMap[customerId] : null;

        final staff = booking['appointment_user_id'];
        final appointmentType = booking['appointment_type_id'];
        final resource = booking['appointment_resource_id'];

        final phone = customer?['phone']?.toString() ?? '';
        final mobile = customer?['mobile']?.toString() ?? '';

        return AppointmentBookingModel(
          id: booking['id'] as int,
          customerId: customerId,
          customerName: customer?['name'] ?? '',
          customerPhone: phone.isNotEmpty ? phone : mobile,
          customerEmail: customer?['email'] ?? '',
          appointmentTypeId: _many2oneId(appointmentType),
          appointmentTypeName: _many2oneName(appointmentType),
          staffId: _many2oneId(staff),
          staffName: _many2oneName(staff),
          resourceId: _many2oneId(resource),
          resourceName: _many2oneName(resource),
          startDateTime: _parseDateTime(booking['event_start']),
          endDateTime: _parseDateTime(booking['event_stop'] ?? event?['stop']),
          status: _mapBookingStatus(event?['appointment_status']),

          // changes
          attendees: attendeesByEventId[eventId] ?? [],
          intakeAnswers: intakeAnswersByEventId[eventId] ?? [],
          bookingLines: bookingLinesByEventId[eventId] ?? [],
          description: (event?['description'] ?? '').toString(),
          videoLink: event?['videocall_location'] is String
              ? event!['videocall_location']
              : '',

          notes: event?['notes'] is String
              ? event!['notes']
              : '',
          accessToken: (event?['access_token'] ?? '').toString(),
        );
      }).toList();

      // Add cancelled events that have no booking line.
      final bookingEventIds = bookingLines
          .map((booking) => _many2oneId(booking['calendar_event_id']))
          .toSet();

      for (final event in events) {
        final eventId = event['id'] as int;
        final status = event['appointment_status']?.toString();

        // Only handle cancelled events without a returned booking line.
        if (status != 'cancelled' || bookingEventIds.contains(eventId)) {
          continue;
        }
        // debugPrint(
        //   'Event ID: $eventId | Access Token: ${event['access_token']}',
        // );
        final staff = event['user_id'];
        final staffIdFromEvent = _many2oneId(staff);

        // Respect My Own when the event has a staff/user value.
        if (!isManager && staffId != null && staffIdFromEvent != staffId) {
          continue;
        }

        final eventPartnerIds = event['partner_ids'] as List? ?? [];
        final customerId = eventPartnerIds.isNotEmpty
            ? eventPartnerIds.first as int
            : null;
        final customer = customerId != null ? partnerMap[customerId] : null;

        final appointmentType = event['appointment_type_id'];
        final resourceIds = event['resource_ids'] as List? ?? [];
        final resource = resourceIds.isNotEmpty ? resourceIds.first : null;

        final phone = customer?['phone']?.toString() ?? '';
        final mobile = customer?['mobile']?.toString() ?? '';

        newBookings.add(
          AppointmentBookingModel(
            // No booking-line ID exists, so use the calendar event ID.
            id: eventId,
            customerId: customerId,
            customerName: customer?['name'] ?? '',
            customerPhone: phone.isNotEmpty ? phone : mobile,
            customerEmail: customer?['email'] ?? '',
            appointmentTypeId: _many2oneId(appointmentType),
            appointmentTypeName: _many2oneName(appointmentType),
            staffId: staffIdFromEvent,
            staffName: _many2oneName(staff),
            resourceId: _many2oneId(resource),
            resourceName: _many2oneName(resource),
            startDateTime: _parseDateTime(event['start']),
            endDateTime: _parseDateTime(event['stop']),
            status: _mapBookingStatus(status),
            attendees: attendeesByEventId[eventId] ?? [],
            intakeAnswers: intakeAnswersByEventId[eventId] ?? [],
            bookingLines: bookingLinesByEventId[eventId] ?? [],
            description: (event['description'] ?? '').toString(),
            videoLink: (event['videocall_location'] ?? '').toString(),
            notes: (event['notes'] ?? '').toString(),
            accessToken: (event['access_token'] ?? '').toString(),
          ),
        );
      }

      if (loadMore) {
        _bookings = [..._bookings, ...newBookings];
      } else {
        _bookings = newBookings;
      }

      for (final booking in _bookings) {
        debugPrint(
          'Appointment ID: ${booking.id} | '
          'Customer: ${booking.customerName} | '
          'Status: ${booking.status}',
        );
        //   // debugPrint('EVENT ID: ${booking.id}');
        debugPrint('BOOKING LINES: ${booking.bookingLines}');
        debugPrint('Appointment ID: ${booking.id}');
        debugPrint('Calendar Event ID: ${booking.calendarEventId}');
      }
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint('Fetch bookings error: $e');
    } finally {
      _isLoading = false;
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  int? _many2oneId(dynamic value) {
    if (value is List && value.isNotEmpty) {
      return value[0] as int?;
    }

    if (value is int) {
      return value;
    }

    return null;
  }

  String _many2oneName(dynamic value) {
    if (value is List && value.length > 1) {
      return value[1]?.toString() ?? '';
    }

    return '';
  }

  DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;

    var dateString = value.toString().replaceFirst(' ', 'T');

    // Odoo often returns UTC datetime without a timezone suffix.
    if (!dateString.endsWith('Z') &&
        !dateString.contains('+') &&
        !RegExp(r'-\d{2}:\d{2}$').hasMatch(dateString)) {
      dateString += 'Z';
    }

    return DateTime.tryParse(dateString)?.toLocal();
  }

  String _mapBookingStatus(dynamic value) {
    switch (value?.toString()) {
      case 'request':
        return 'request';

      case 'booked':
        return 'booked';

      case 'attended':
        return 'attended';

      case 'no_show':
        return 'no_show';

      case 'cancelled':
        return 'cancelled';

      default:
        return '';
    }
  }

  void clearBookings() {
    _bookings = [];
    _groups = [];
    _offset = 0;
    _totalEventCount = 0;
    _hasMore = true;
    _errorMessage = null;

    exitSelectionMode();
    notifyListeners();
  }

  Future<void> fetchChatterMessages({
    required OdooClient client,
    required int eventId,
  }) async {
    _isLoadingChatter = true;
    _chatterErrorMessage = null;
    _chatterMessages = [];
    notifyListeners();

    try {
      _chatterMessages = await _service.fetchChatterMessages(
        client: client,
        eventId: eventId,
      );

      // debugPrint('Chatter messages loaded: ${_chatterMessages.length}');
    } catch (e) {
      _chatterErrorMessage = e.toString();
      debugPrint('Fetch chatter messages error: $e');
    } finally {
      _isLoadingChatter = false;
      notifyListeners();
    }
  }

  //
  Future<void> searchCustomers({
    required OdooClient client,
    String searchQuery = '',
  }) async {
    _isLoadingCustomers = true;
    _customerError = null;
    notifyListeners();

    try {
      _customers = await _service.searchCustomers(
        client: client,
        searchQuery: searchQuery,
      );
    } catch (e) {
      _customerError = e.toString();
      debugPrint('Customer search error: $e');
    } finally {
      _isLoadingCustomers = false;
      notifyListeners();
    }
  }

  Future<void> fetchAppointmentTypes({required OdooClient client}) async {
    _isLoadingAppointmentTypes = true;
    notifyListeners();

    try {
      _appointmentTypes = await _service.fetchAppointmentTypes(client: client);
    } catch (e) {
      debugPrint('Appointment type fetch error: $e');
    } finally {
      _isLoadingAppointmentTypes = false;
      notifyListeners();
    }
  }

  Future<void> fetchAllAttendees({required OdooClient client}) async {
    _isLoadingAttendees = true;
    notifyListeners();

    try {
      _attendees = await _service.fetchAllAttendees(client: client);
    } catch (e) {
      debugPrint('Fetch attendees error: $e');
    } finally {
      _isLoadingAttendees = false;
      notifyListeners();
    }
  }
  // changing the staff user method

  Future<void> fetchStaffUsersForAppointmentType({
    required OdooClient client,
    required int appointmentTypeId,
  }) async {
    _isLoadingStaffUsers = true;
    _staffUsers = [];
    notifyListeners();

    try {
      _staffUsers = await _service.fetchStaffUsersForAppointmentType(
        client: client,
        appointmentTypeId: appointmentTypeId,
      );
    } catch (e) {
      debugPrint('Fetch staff users error: $e');
    } finally {
      _isLoadingStaffUsers = false;
      notifyListeners();
    }
  }

  Future<int> createAppointmentBookingLine({
    required OdooClient client,
    required int eventId,
    required int organizerId,
    int? resourceId,
    int capacityReserved = 1,
  }) async {
    return await _service.createAppointmentBookingLine(
      client: client,
      eventId: eventId,
      organizerId: organizerId,
      resourceId: resourceId,
      capacityReserved: capacityReserved,
    );
  }

  Future<int> createCalendarEvent({
    required OdooClient client,
    required String name,
    required int appointmentTypeId,
    required int organizerId,
    required List<int> attendeePartnerIds,
    required DateTime start,
    required DateTime end,
    required String notes,
  }) async {
    return await _service.createCalendarEvent(
      client: client,
      name: name,
      appointmentTypeId: appointmentTypeId,
      organizerId: organizerId,
      attendeePartnerIds: attendeePartnerIds,
      start: start,
      end: end,
      notes: notes,
    );
  }

  //
  // Future<void> debugBookingLineFields({required OdooClient client}) async {
  //   await _service.debugBookingLineFields(client: client);
  // }

  Future<void> searchAttendees({
    required OdooClient client,
    required String search,
  }) async {
    if (search.trim().isEmpty) {
      _attendeeSearchResults = [];
      notifyListeners();
      return;
    }

    _isSearchingAttendees = true;
    notifyListeners();

    try {
      _attendeeSearchResults = await _service.searchAttendees(
        client: client,
        search: search.trim(),
      );
    } catch (e) {
      debugPrint('Search attendees error: $e');
      _attendeeSearchResults = [];
    } finally {
      _isSearchingAttendees = false;
      notifyListeners();
    }
  }


  Future<void> updateAppointment({
    required OdooClient client,
    required AppointmentBookingModel booking,
    required List<int> attendeePartnerIds,
    required int appointmentTypeId,
    required int staffId,
    required String status,
    required DateTime start,
    required DateTime end,
    required String meetingLink,
    required String notes,
  }) async {
    if (_isUpdatingAppointment) return;

    _isUpdatingAppointment = true;
    notifyListeners();

    try {
      final eventId = booking.calendarEventId;

      if (eventId == null) {
        throw Exception('Calendar event ID is not available.');
      }

      final bookingLineIds = booking.bookingLines
          .map((line) => line['id'])
          .whereType<int>()
          .toList();

      await _service.updateAppointment(
        client: client,
        eventId: eventId,
        bookingLineIds: bookingLineIds,
        attendeePartnerIds: attendeePartnerIds,
        appointmentTypeId: appointmentTypeId,
        staffId: staffId,
        status: status,
        start: start,
        end: end,
        meetingLink: meetingLink,
        notes: notes,
      );

      _bookings = _bookings.map((item) {
        if (item.id != booking.id) return item;

        return item.copyWith(
          status: status,
          staffId: staffId,
        );
      }).toList();
    } finally {
      _isUpdatingAppointment = false;
      notifyListeners();
    }
  }

  Future<List<AppointmentBookingModel>> fetchBookingsByEventIds({
    required OdooClient client,
    required List<int> eventIds,
  }) async {
    if (eventIds.isEmpty) return [];

    try {
      // 1. Fetch complete calendar event details.
      final events = await client.callKw({
        'model': 'calendar.event',
        'method': 'read',
        'args': [eventIds],
        'kwargs': {
          'fields': [
            'id',
            'name',
            'start',
            'stop',
            'partner_ids',
            'access_token',
            'appointment_type_id',
            'user_id',
            'resource_ids',
            'description',
            'notes',
            'appointment_status',
            'attendee_ids',
            'appointment_answer_input_ids',
            'booking_line_ids',
            'videocall_location',
          ],
          'context': {'active_test': false},
        },
      });

      // 2. Fetch related records using your existing service.
      final bookingLines = await _service.fetchBookingLines(
        client: client,
        eventIds: eventIds,
        isManager: true,
      );

      final attendees = await _service.fetchAttendees(
        client: client,
        eventIds: eventIds,
      );

      final intakeAnswers = await _service.fetchIntakeAnswers(
        client: client,
        eventIds: eventIds,
      );

      // 3. Group related records by calendar event ID.
      final attendeesByEventId = <int, List<Map<String, dynamic>>>{};
      for (final item in attendees) {
        final id = _many2oneId(item['event_id']);
        if (id != null) {
          attendeesByEventId.putIfAbsent(id, () => []).add(item);
        }
      }

      final answersByEventId = <int, List<Map<String, dynamic>>>{};
      for (final item in intakeAnswers) {
        final id = _many2oneId(item['calendar_event_id']);
        if (id != null) {
          answersByEventId.putIfAbsent(id, () => []).add(item);
        }
      }

      final linesByEventId = <int, List<Map<String, dynamic>>>{};
      for (final item in bookingLines) {
        final id = _many2oneId(item['calendar_event_id']);
        if (id != null) {
          linesByEventId.putIfAbsent(id, () => []).add(item);
        }
      }

      // 4. Fetch customer/partner details.
      final partnerIds = <int>{};

      for (final event in events) {
        final partners = event['partner_ids'] as List? ?? [];
        partnerIds.addAll(partners.whereType<int>());
      }

      final partners = partnerIds.isEmpty
          ? <Map<String, dynamic>>[]
          : await _service.fetchPartners(
        client: client,
        partnerIds: partnerIds.toList(),
      );

      final partnerMap = {
        for (final partner in partners) partner['id'] as int: partner,
      };

      final eventMap = {
        for (final event in events) event['id'] as int: event,
      };

      // 5. Build complete appointment models.
      final result = <AppointmentBookingModel>[];

      for (final booking in bookingLines) {
        final eventId = _many2oneId(booking['calendar_event_id']);
        final event = eventMap[eventId];

        if (event == null) continue;

        final eventPartnerIds = event['partner_ids'] as List? ?? [];
        final customerId = eventPartnerIds.isNotEmpty
            ? eventPartnerIds.first as int
            : null;

        final customer = customerId != null
            ? partnerMap[customerId]
            : null;

        final staff = booking['appointment_user_id'];
        final type = booking['appointment_type_id'];
        final resource = booking['appointment_resource_id'];

        final phone = customer?['phone']?.toString() ?? '';

        result.add(
          AppointmentBookingModel(
            id: booking['id'] as int,
            customerId: customerId,
            customerName: customer?['name'] ?? '',
            customerPhone: phone,
            customerEmail: customer?['email'] ?? '',
            appointmentTypeId: _many2oneId(type),
            appointmentTypeName: _many2oneName(type),
            staffId: _many2oneId(staff),
            staffName: _many2oneName(staff),
            resourceId: _many2oneId(resource),
            resourceName: _many2oneName(resource),
            startDateTime: _parseDateTime(booking['event_start']),
            endDateTime: _parseDateTime(
              booking['event_stop'] ?? event['stop'],
            ),
            status: _mapBookingStatus(event['appointment_status']),
            attendees: attendeesByEventId[eventId] ?? [],
            intakeAnswers: answersByEventId[eventId] ?? [],
            bookingLines: linesByEventId[eventId] ?? [],
            description: (event['description'] ?? '').toString(),
            videoLink: (event['videocall_location'] ?? '').toString(),
            notes: (event['notes'] ?? '').toString(),
            accessToken: (event['access_token'] ?? '').toString(),
          ),
        );
      }

      // 6. Include cancelled events without booking lines.
      final eventsWithLines = bookingLines
          .map((line) => _many2oneId(line['calendar_event_id']))
          .toSet();

      for (final event in events) {
        final eventId = event['id'] as int;

        if (event['appointment_status'] != 'cancelled' ||
            eventsWithLines.contains(eventId)) {
          continue;
        }

        final staff = event['user_id'];
        final partnerIds = event['partner_ids'] as List? ?? [];
        final customerId =
        partnerIds.isNotEmpty ? partnerIds.first as int : null;
        final customer =
        customerId != null ? partnerMap[customerId] : null;

        final resourceIds = event['resource_ids'] as List? ?? [];
        final resource = resourceIds.isNotEmpty ? resourceIds.first : null;

        result.add(
          AppointmentBookingModel(
            id: eventId,
            customerId: customerId,
            customerName: customer?['name'] ?? '',
            customerPhone: customer?['phone']?.toString() ?? '',
            customerEmail: customer?['email'] ?? '',
            appointmentTypeId: _many2oneId(event['appointment_type_id']),
            appointmentTypeName: _many2oneName(
              event['appointment_type_id'],
            ),
            staffId: _many2oneId(staff),
            staffName: _many2oneName(staff),
            resourceId: _many2oneId(resource),
            resourceName: _many2oneName(resource),
            startDateTime: _parseDateTime(event['start']),
            endDateTime: _parseDateTime(event['stop']),
            status: 'cancelled',
            attendees: attendeesByEventId[eventId] ?? [],
            intakeAnswers: answersByEventId[eventId] ?? [],
            bookingLines: linesByEventId[eventId] ?? [],
            description: (event['description'] ?? '').toString(),
            videoLink: (event['videocall_location'] ?? '').toString(),
            notes: (event['notes'] ?? '').toString(),
            accessToken: (event['access_token'] ?? '').toString(),
          ),
        );
      }

      return result;
    } catch (e) {
      debugPrint('Report bookings fetch error: $e');
      rethrow;
    }
  }
}

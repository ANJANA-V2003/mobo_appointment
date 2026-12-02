import 'package:flutter/widgets.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_filter_model.dart';
import 'package:mobo_appointment_project/features/appointments/services/appointment_domain_service.dart';
import 'package:odoo_rpc/odoo_rpc.dart';

class AppointmentBookingService {
  final AppointmentDomainService _domainService = AppointmentDomainService();

  Future<List<Map<String, dynamic>>> fetchBookingLines({
    required OdooClient client,
    required List<int> eventIds,
    int? staffId,
    bool isManager = false,
  }) async {
    if (eventIds.isEmpty) return [];

    final domain = <dynamic>[
      ['calendar_event_id', 'in', eventIds],
    ];

    if (!isManager && staffId != null) {
      domain.add(['appointment_user_id', '=', staffId]);
    }

    debugPrint('======Booking Line Domain: $domain');

    final result = await client.callKw({
      'model': 'appointment.booking.line',
      'method': 'search_read',
      'args': [],
      'kwargs': {
        'domain': domain,
        'fields': [
          'id',
          'display_name',
          'appointment_user_id',
          'appointment_type_id',
          'appointment_resource_id',
          'event_start',
          'event_stop',
          'calendar_event_id',
          'active',
        ],
        'order': 'event_start asc',
      },
    });

    debugPrint('Booking lines returned: $result');

    if (result is! List || result.isEmpty) {
      return [];
    }

    return result
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<List<Map<String, dynamic>>> fetchCalendarEvents({
    required OdooClient client,
    required DateTime startDate,
    required DateTime endDate,
    Set<String> statuses = const {},
    int limit = 20,
    int offset = 0,
  }) async {
    final domain = _domainService.buildEventDomain(
      startDate: startDate,
      endDate: endDate,
      statuses: statuses,
    );

    debugPrint('Selected statuses: $statuses');
    debugPrint('Calendar Event Domain: $domain');
    debugPrint('Pagination: limit=$limit, offset=$offset');

    final result = await client.callKw({
      'model': 'calendar.event',
      'method': 'search_read',
      'args': [],
      'kwargs': {
        'domain': domain,
        'fields': [
          'id',
          'name',
          'start',
          'stop',
          'partner_ids',
          'appointment_type_id',
          'user_id',
          'resource_ids',
          'description',
          'location',
          'appointment_status',
          'active',
        ],
        'order': 'start asc, id asc',
        'limit': limit,
        'offset': offset,
        'context': {
          'active_test': false,
        },
      },
    });
    debugPrint('bookingField: $result');
    if (result is! List || result.isEmpty) {
      return [];
    }

    return result
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<List<List<dynamic>>> fetchCalendarEventGroups({
    required OdooClient client,
    required DateTime startDate,
    required DateTime endDate,
    Set<String> statuses = const {},
    required String groupByField,
  }) async {
    final domain = _domainService.buildEventDomain(
      startDate: startDate,
      endDate: endDate,
      statuses: statuses,
    );

    final groupingDomain = [
      ...domain,
      ['appointment_type_id', '!=', false],
    ];

    final result = await client.callKw({
      'model': 'calendar.event',
      'method': 'read_group',
      'args': [
        groupingDomain,
        [groupByField],
        ['__count'],
      ],
      'kwargs':{}
    });

    debugPrint('Group By Field: $groupByField');
    debugPrint('Group Results: $result');

    if (result is! List) {
      return [];
    }

    return result
        .whereType<List>()
        .map((group) => List<dynamic>.from(group))
        .toList();
  }

  Future<List<Map<String, dynamic>>> fetchPartners({
    required OdooClient client,
    required List<int> partnerIds,
  }) async {
    if (partnerIds.isEmpty) return [];

    final result = await client.callKw({
      'model': 'res.partner',
      'method': 'search_read',
      'args': [],
      'kwargs': {
        'domain': [
          ['id', 'in', partnerIds],
        ],
        'fields': ['id', 'name', 'phone', 'email'],
      },
    });

    if (result is! List || result.isEmpty) {
      return [];
    }

    return result
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String? getGroupByField(AppointmentGroupBy groupBy) {
    switch (groupBy) {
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

  Future<int> fetchCalendarEventCount({
    required OdooClient client,
    required DateTime startDate,
    required DateTime endDate,
    Set<String> statuses = const {},
  }) async {
    final domain = _domainService.buildEventDomain(
      startDate: startDate,
      endDate: endDate,
      statuses: statuses,
    );

    final result = await client.callKw({
      'model': 'calendar.event',
      'method': 'search_count',
      'args': [domain],
      'kwargs': {},
    });

    return result is int ? result : 0;
  }
}

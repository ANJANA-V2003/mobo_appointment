import 'package:flutter/widgets.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_filter_model.dart';
import 'package:mobo_appointment_project/features/appointments/services/booking_services/appointment_domain_service.dart';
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
    int? limit = 10,
    int offset = 5,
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
          'access_token',
          'appointment_type_id',
          'user_id',
          'resource_ids',
          'description',
          'notes',
          'location',
          'appointment_status',
          'active',

          // changes
          'attendee_ids',
          'appointment_answer_input_ids',
          'booking_line_ids',
          'videocall_location',
        ],
        'order': 'start asc, id asc',
        if (limit != null) 'limit': limit,
        // 'limit': limit,
        'offset': offset,
        'context': {'active_test': false},
      },
    });

    debugPrint('============ACCESS_TOKEN: $result');

    for (final event in result) {
      // debugPrint('========== EVENT DETAILS ==========');
      event.forEach((key, value) {
        debugPrint('$key: $value');
      });
      // debugPrint('CALENDAR EVENT: $event');

    }
    // debugPrint('bookingField: $result');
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
      'kwargs': {},
    });

    // debugPrint('Group By Field: $groupByField');
    // debugPrint('Group Results: $result');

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

  // changes
  Future<List<Map<String, dynamic>>> fetchAttendees({
    required OdooClient client,
    required List<int> eventIds,
  }) async {
    if (eventIds.isEmpty) return [];

    final result = await client.callKw({
      'model': 'calendar.attendee',
      'method': 'search_read',
      'args': [],
      'kwargs': {
        'domain': [
          ['event_id', 'in', eventIds],
        ],
        'fields': [
          'id',
          'event_id',
          'partner_id',
          'display_name',
          'email',
          'phone',
          'common_name',
          'state',
          'availability',
        ],
      },
    });

    debugPrint('========== ATTENDEES RESULT ==========');
    debugPrint('$result');

    if (result is! List || result.isEmpty) {
      return [];
    }

    return result
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // the booking creation methods

  Future<List<Map<String, dynamic>>> searchCustomers({
    required OdooClient client,
    String searchQuery = '',
  }) async {
    final domain = <dynamic>[
      ['customer_rank', '>', 0],
    ];

    if (searchQuery.trim().isNotEmpty) {
      final query = searchQuery.trim();

      domain.addAll([
        '|',
        '|',
        ['name', 'ilike', query],
        ['phone', 'ilike', query],
        ['email', 'ilike', query],
      ]);
    }

    final result = await client.callKw({
      'model': 'res.partner',
      'method': 'search_read',
      'args': [],
      'kwargs': {
        'domain': domain,
        'fields': [
          'id',
          'name',
          'phone',
          'email',
        ],
        'order': 'name asc',
        'limit': 50,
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



  Future<List<Map<String, dynamic>>> fetchAppointmentTypes({
    required OdooClient client,
  }) async {
    try {
      final result = await client.callKw({
        'model': 'appointment.type',
        'method': 'search_read',
        'args': [],
        'kwargs': {
          'fields': ['id', 'name'],
          'order': 'name asc',
        },
      });

      // debugPrint("Appointment types : ${result}");

      return List<Map<String, dynamic>>.from(result);
    } catch (e) {
      debugPrint('Fetch appointment types error: $e');
      rethrow;
    }
  }


  Future<List<Map<String, dynamic>>> fetchAllAttendees({
    required OdooClient client,
  }) async {
    try {
      // Fetch all existing calendar event IDs.
      final events = await client.callKw({
        'model': 'calendar.event',
        'method': 'search_read',
        'args': [],
        'kwargs': {
          'fields': ['id'],
        },
      });

      if (events is! List || events.isEmpty) return [];

      final eventIds = events
          .whereType<Map>()
          .map((event) => event['id'] as int)
          .toList();

      // Reuse your existing attendee method.
      final attendees = await fetchAttendees(
        client: client,
        eventIds: eventIds,
      );

      // Keep only unique partners.
      final uniqueAttendees = <int, Map<String, dynamic>>{};

      for (final attendee in attendees) {
        final partner = attendee['partner_id'];

        if (partner is List && partner.isNotEmpty) {
          final partnerId = partner[0] as int;
          uniqueAttendees.putIfAbsent(partnerId, () => attendee);
        }
      }

      return uniqueAttendees.values.toList();
    } catch (e) {
      debugPrint('Fetch all attendees error: $e');
      rethrow;
    }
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
        'fields': [
          'partner_id',
          'display_name',
          'common_name',
          'email',
        ],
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


  Future<List<Map<String, dynamic>>> fetchStaffUsersForAppointmentType({
    required OdooClient client,
    required int appointmentTypeId,
  }) async {
    final result = await client.callKw({
      'model': 'appointment.type',
      'method': 'read',
      'args': [
        [appointmentTypeId],
      ],
      'kwargs': {
        'fields': ['staff_user_ids', 'responsible_id'],
      },
    });

    if (result is! List || result.isEmpty) return [];

    final appointmentType = result[0];

    final staffIds = List<int>.from(
      appointmentType['staff_user_ids'] ?? [],
    );

// Use Responsible as fallback when no staff are assigned.
    final responsible = appointmentType['responsible_id'];

    if (staffIds.isEmpty &&
        responsible is List &&
        responsible.isNotEmpty) {
      staffIds.add(responsible[0] as int);
    }

    debugPrint('Responsible: $responsible');
    debugPrint('Final Staff IDs: $staffIds');

    if (staffIds.isEmpty) return [];

    if (staffIds.isEmpty) return [];

    final staffResult = await client.callKw({
      'model': 'res.users',
      'method': 'search_read',
      'args': [
        [
          ['id', 'in', staffIds],
        ],
      ],
      'kwargs': {
        'fields': ['id', 'name', 'partner_id'],
        'order': 'name asc',
      },
    });

    return List<Map<String, dynamic>>.from(staffResult);
  }

// creates the actual calendar event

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
    final result = await client.callKw({
      'model': 'calendar.event',
      'method': 'create',
      'args': [
        {
          'name': name,
          'appointment_type_id': appointmentTypeId,
          'user_id': organizerId,
          'partner_ids': [
            [6, 0, attendeePartnerIds],
          ],
          'start': start.toUtc().toString().substring(0, 19),
          'stop': end.toUtc().toString().substring(0, 19),
          'appointment_status': 'booked',
          'description': notes,
        },
      ],
      'kwargs': {},
    });

    return result as int;
  }

  // links it to the appointment module booking system.

  Future<int> createAppointmentBookingLine({
    required OdooClient client,
    required int eventId,
    required int organizerId,
    int? resourceId,
    int capacityReserved = 1,
  }) async {
    final values = {
      'calendar_event_id': eventId,
      'appointment_user_id': organizerId,
      'capacity_reserved': capacityReserved,
      if (resourceId != null)
        'appointment_resource_id': resourceId,
    };

    final result = await client.callKw({
      'model': 'appointment.booking.line',
      'method': 'create',
      'args': [values],
      'kwargs': {},
    });

    return result as int;
  }

  //

  Future<List<Map<String, dynamic>>> fetchIntakeAnswers({
    required OdooClient client,
    required List<int> eventIds,
  }) async {
    if (eventIds.isEmpty) return [];

    // Fetch intake answer records
    final result = await client.callKw({
      'model': 'appointment.answer.input',
      'method': 'search_read',
      'args': [],
      'kwargs': {
        'domain': [
          ['calendar_event_id', 'in', eventIds],
        ],
        'fields': [
          'id',
          'calendar_event_id',
          'question_id',
          'value_answer_id',
          'value_text_box',
          'question_type',
          'partner_id',
        ],
      },
    });

    debugPrint('========== INTAKE ANSWERS RAW ==========');
    debugPrint('$result');

    if (result is! List || result.isEmpty) {
      return [];
    }

    final answers = result
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    // Collect question IDs
    final questionIds = answers
        .map((item) => _many2oneId(item['question_id']))
        .whereType<int>()
        .toSet()
        .toList();

    // Collect selected answer IDs
    final selectedAnswerIds = answers
        .map((item) => _many2oneId(item['value_answer_id']))
        .whereType<int>()
        .toSet()
        .toList();

    // Fetch question details
    final questions = questionIds.isEmpty
        ? <Map<String, dynamic>>[]
        : await _fetchRelatedRecords(
            client: client,
            model: 'appointment.question',
            ids: questionIds,
          );

    // Fetch selected answer details
    final selectedAnswers = selectedAnswerIds.isEmpty
        ? <Map<String, dynamic>>[]
        : await _fetchRelatedRecords(
            client: client,
            model: 'appointment.answer',
            ids: selectedAnswerIds,
          );

    final questionMap = {for (final item in questions) item['id'] as int: item};

    final answerMap = {
      for (final item in selectedAnswers) item['id'] as int: item,
    };

    // Combine question and answer information
    return answers.map((item) {
      final questionId = _many2oneId(item['question_id']);
      final answerId = _many2oneId(item['value_answer_id']);

      final question = questionMap[questionId];
      final selectedAnswer = answerMap[answerId];

      return {
        ...item,
        'questionName': question?['name'] ?? '',
        'selectedAnswerName': selectedAnswer?['name'] ?? '',
        'textAnswer': item['value_text_box'] ?? '',
      };
    }).toList();
  }

  // to get the id
  int? _many2oneId(dynamic value) {
    if (value is List && value.isNotEmpty) {
      return value[0] as int?;
    }

    if (value is int) {
      return value;
    }

    return null;
  }

  // to get the name
  // String _many2oneName(dynamic value) {
  //   if (value is List && value.length > 1) {
  //     return value[1]?.toString() ?? '';
  //   }
  //
  //   return '';
  // }

  Future<List<Map<String, dynamic>>> _fetchRelatedRecords({
    required OdooClient client,
    required String model,
    required List<int> ids,
  }) async {
    if (ids.isEmpty) return [];

    final result = await client.callKw({
      'model': model,
      'method': 'search_read',
      'args': [],
      'kwargs': {
        'domain': [
          ['id', 'in', ids],
        ],
        'fields': ['id', 'name'],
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

  Future<List<Map<String, dynamic>>> fetchChatterMessages({
    required OdooClient client,
    required int eventId,
  }) async {
    final result = await client.callKw({
      'model': 'mail.message',
      'method': 'search_read',
      'args': [],
      'kwargs': {
        'domain': [
          ['model', '=', 'calendar.event'],
          ['res_id', '=', eventId],
          // [
          //   'message_type',
          //   'not in',
          //   ['user_notification', 'auto_comment'],
          // ],
        ],
        'fields': [
          'id',
          'body',
          'date',
          'author_id',
          'email_from',
          'message_type',
          'subtype_id',
        ],
        'order': 'date asc, id asc',
      },
    });

    debugPrint('========== CHATTER MESSAGES ==========');
    debugPrint('$result');

    if (result is! List || result.isEmpty) {
      return [];
    }
    final authorIds = result
        .map((message) {
          final author = message['author_id'];

          if (author is List && author.isNotEmpty) {
            return author[0] as int;
          }

          return null;
        })
        .whereType<int>()
        .toSet()
        .toList();

    if (authorIds.isNotEmpty) {
      final partners = await client.callKw({
        'model': 'res.partner',
        'method': 'read',
        'args': [authorIds],
        'kwargs': {
          'fields': ['id', 'image_128'],
        },
      });

      final authorImages = <int, String>{};

      if (partners is List) {
        for (final partner in partners.whereType<Map>()) {
          final partnerId = partner['id'] as int?;
          final image = _extractBase64Image(partner['image_128']);

          if (partnerId != null && image != null) {
            authorImages[partnerId] = image;
          }
        }
      }

      for (final message in result.whereType<Map>()) {
        final author = message['author_id'];

        if (author is List && author.isNotEmpty) {
          final authorId = author[0] as int?;
          message['author_image'] = authorId != null
              ? authorImages[authorId]
              : null;
        }
      }
    }

    return result
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String? _extractBase64Image(dynamic imageData) {
    if (imageData == null || imageData == false) {
      return null;
    }

    dynamic content = imageData;

    if (imageData is Map) {
      content = imageData['content'];
    }

    if (content == null || content == false) {
      return null;
    }

    final image = content.toString().trim();

    return image.isEmpty ? null : image;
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


  Future<void> updateAppointment({
    required OdooClient client,
    required int eventId,
    required List<int> bookingLineIds,
    required List<int> attendeePartnerIds,
    required int appointmentTypeId,
    required int staffId,
    required String status,
    required DateTime start,
    required DateTime end,
    required String meetingLink,
    required String notes,
  }) async {
    if (end.isBefore(start) || end.isAtSameMomentAs(start)) {
      throw Exception('End time must be after start time.');
    }

    // Read existing participants so we preserve other attendees.
    final eventResult = await client.callKw({
      'model': 'calendar.event',
      'method': 'read',
      'args': [
        [eventId],
      ],
      'kwargs': {
        'fields': ['id', 'partner_ids'],
      },
    });

    if (eventResult is! List || eventResult.isEmpty) {
      throw Exception('Appointment event was not found.');
    }

    // final event = Map<String, dynamic>.from(eventResult.first as Map);

    // final existingPartnerIds = List<int>.from(
    //   event['partner_ids'] ?? [],
    // );

    // Replace the old customer while preserving other participants.
    // final updatedPartnerIds = existingPartnerIds
    //     .where((id) => id != oldCustomerId)
    //     .toSet()
    //     .toList();

    // if (!updatedPartnerIds.contains(customerId)) {
    //   updatedPartnerIds.add(customerId);
    // }

    String toOdooDateTime(DateTime dateTime) {
      return dateTime.toUtc().toString().substring(0, 19);
    }

    // 1. Update the existing calendar event.
    final eventUpdated = await client.callKw({
      'model': 'calendar.event',
      'method': 'write',
      'args': [
        [eventId],
        {
          'partner_ids': [
            [6, 0, attendeePartnerIds],
          ],
          'appointment_type_id': appointmentTypeId,
          'user_id': staffId,
          'appointment_status': status,
          'start': toOdooDateTime(start),
          'stop': toOdooDateTime(end),
          'videocall_location': meetingLink.trim(),
          'notes': notes.trim(),
        },
      ],
      'kwargs': {},
    });

    if (eventUpdated != true) {
      throw Exception('Could not update the calendar event.');
    }

    // 2. Update related appointment booking lines.
    if (bookingLineIds.isNotEmpty) {
      final linesUpdated = await client.callKw({
        'model': 'appointment.booking.line',
        'method': 'write',
        'args': [
          bookingLineIds,
          {
            'appointment_user_id': staffId,
            'appointment_type_id': appointmentTypeId,
          },
        ],
        'kwargs': {},
      });

      if (linesUpdated != true) {
        throw Exception('Could not update the appointment booking lines.');
      }
    }
  }


// // temporary
  //
  // Future<void> debugBookingLineFields({
  //   required OdooClient client,
  // }) async {
  //   final result = await client.callKw({
  //     'model': 'appointment.booking.line',
  //     'method': 'fields_get',
  //     'args': [],
  //     'kwargs': {
  //       'attributes': [
  //         'string',
  //         'type',
  //         'required',
  //         'readonly',
  //         'relation',
  //       ],
  //     },
  //   });
  //
  //   if (result is Map) {
  //     result.forEach((name, details) {
  //       debugPrint('$name: $details');
  //     });
  //   }
  // }
}

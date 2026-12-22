import 'package:flutter/widgets.dart';
import 'package:mobo_appointment_project/features/appointment_type/models/unique_slot_model.dart';
import 'package:mobo_appointment_project/features/appointment_type/models/weekly_slot_model.dart';
import 'package:odoo_rpc/odoo_rpc.dart';

class AppointmentTypeService {
  Future<List<Map<String, dynamic>>> fetchAppointmentTypes({
    required OdooClient client,
  }) async {
    try {
      final result = await client.callKw({
        'model': 'appointment.type',
        'method': 'search_read',
        'args': [],
        'kwargs': {
          'fields': [
            'id',
            'name',
            'appointment_duration',
            'location',
            'schedule_based_on',
            'assignment_method',
            'active',
            'resource_ids',
            'staff_user_ids',
            'is_published',
            //
            'appointment_tz',
            'min_schedule_hours',
            'min_cancellation_hours',
            'max_schedule_days',
            'allow_guests',
            'auto_confirm',
            'message_confirmation',
            'category',
          ],
          'order': 'name asc',
        },
      });

      if (result is! List || result.isEmpty) {
        return [];
      }

      return result
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } catch (e) {
      debugPrint('Fetch appointment types error: $e');
      rethrow;
    }
  }

  Future<List<Map<String, String>>> fetchTimezones({
    required OdooClient client,
  }) async {
    try {
      final result = await client.callKw({
        'model': 'appointment.type',
        'method': 'fields_get',
        'args': [
          ['appointment_tz'],
        ],
        'kwargs': {
          'attributes': ['selection'],
        },
      });

      if (result is! Map || result['appointment_tz'] == null) {
        return [];
      }

      final field = result['appointment_tz'];

      if (field is! Map || field['selection'] is! List) {
        return [];
      }

      final selections = field['selection'] as List;

      return selections.map((item) {
        return {'value': item[0].toString(), 'label': item[1].toString()};
      }).toList();
    } catch (e) {
      debugPrint('Fetch timezones error: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> fetchAppointmentTemplates({
    required OdooClient client,
  }) async {
    final result = await client.callKw({
      'model': 'appointment.type',
      'method': 'get_appointment_type_templates_data',
      'args': [],
      'kwargs': {},
    });

    return Map<String, dynamic>.from(result);
  }

  Future<Map<String, dynamic>?> fetchAppointmentTypeById({
    required OdooClient client,
    required int appointmentTypeId,
  }) async {
    try {
      final result = await client.callKw({
        'model': 'appointment.type',
        'method': 'read',
        'args': [
          [appointmentTypeId],
        ],
        'kwargs': {
          'fields': [
            'id',
            'name',
            'active',
            'is_published',

            // Appointment configuration
            'appointment_duration',
            'appointment_tz',
            'location',
            'location_id',
            'event_videocall_source',

            // Scheduling
            'category',
            'category_slot_scheduling',
            'schedule_based_on',
            'assignment_method',
            'select_first',
            'is_date_first',

            // Staff and resources
            'staff_user_ids',
            'resource_ids',
            'manage_capacity',
            'resource_total_capacity',
            'user_capacity',
            'max_bookings',

            // Booking rules
            'min_schedule_hours',
            'min_cancellation_hours',
            'max_schedule_days',

            // Booking options
            'allow_guests',
            'auto_confirm',
            'message_intro',
            'message_confirmation',

            // Payment
            'has_payment_step',
            'product_id',
            'product_currency_id',
            'product_lst_price',

            // Related configurations
            'slot_ids',
            'question_ids',
            'reminder_ids',

            // Email templates
            'booked_mail_template_id',
            'canceled_mail_template_id',
            'feedback_mail_template_id',
          ],
        },
      });

      if (result is List && result.isNotEmpty) {
        return Map<String, dynamic>.from(result.first);
      }

      return null;
    } catch (e) {
      debugPrint('Fetch appointment type by ID error: $e');
      rethrow;
    }
  }

  Future<List<WeeklySlotModel>> fetchWeeklySlots({
    required OdooClient client,
    required List<int> slotIds,
  }) async {
    if (slotIds.isEmpty) return [];

    try {
      final result = await client.callKw({
        'model': 'appointment.slot',
        'method': 'read',
        'args': [slotIds],
        'kwargs': {
          'fields': [
            'id',
            'weekday',
            'start_hour',
            'end_hour',
            'slot_type',
            'allday',
          ],
        },
      });

      if (result is! List) return [];

      final slots = <WeeklySlotModel>[];

      for (final item in result) {
        final slot = Map<String, dynamic>.from(item);

        if (slot['slot_type'] != 'recurring') continue;

        slots.add(WeeklySlotModel.fromJson(slot));
      }

      slots.sort((a, b) {
        final dayComparison = a.weekday.compareTo(b.weekday);

        if (dayComparison != 0) {
          return dayComparison;
        }

        return a.startHour.compareTo(b.startHour);
      });

      return slots;
    } catch (e) {
      debugPrint('Fetch weekly slots error: $e');
      rethrow;
    }
  }

  Future<List<UniqueSlotModel>> fetchUniqueSlots({
    required OdooClient client,
    required List<int> slotIds,
  }) async {
    if (slotIds.isEmpty) return [];

    try {
      final result = await client.callKw({
        'model': 'appointment.slot',
        'method': 'read',
        'args': [slotIds],
        'kwargs': {
          'fields': [
            'id',
            'start_datetime',
            'end_datetime',
            'slot_type',
            'allday',
          ],
        },
      });

      if (result is! List) return [];

      DateTime? parseOdooDate(dynamic value) {
        if (value == null || value == false) return null;

        final dateString = value.toString().trim();

        if (dateString.isEmpty || dateString == 'false') {
          return null;
        }

        final normalized = dateString.replaceFirst(' ', 'T');

        final date = DateTime.parse(
          normalized.endsWith('Z') ? normalized : '${normalized}Z',
        );

        return date.toLocal();
      }

      final slots = <UniqueSlotModel>[];

      for (final item in result) {
        final slot = Map<String, dynamic>.from(item);

        // Only display custom one-time slots.
        if (slot['slot_type'] != 'unique') {
          continue;
        }

        final start = parseOdooDate(slot['start_datetime']);
        final end = parseOdooDate(slot['end_datetime']);

        // Ignore records without valid dates.
        if (start == null || end == null) {
          continue;
        }

        slots.add(
          UniqueSlotModel(
            id: slot['id'] as int,
            start: start,
            end: end,
          ),
        );
      }

      slots.sort((a, b) => a.start.compareTo(b.start));

      debugPrint('FETCHED UNIQUE SLOTS: ${slots.length}');

      return slots;
    } catch (e) {
      debugPrint('Fetch unique slots error: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> fetchStaffUsers({
    required OdooClient client,
    required List<int> staffIds,
  }) async {
    if (staffIds.isEmpty) return [];

    final result = await client.callKw({
      'model': 'res.users',
      'method': 'search_read',
      'args': [],
      'kwargs': {
        'domain': [
          ['id', 'in', staffIds], // to fetch users whose id are in staff-id's.
        ],
        'fields': ['id', 'name', 'partner_id'],
        'order': 'name asc',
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

  Future<List<Map<String, dynamic>>> fetchAvailableStaffUsers({
    required OdooClient client,
  }) async {
    try {
      final result = await client.callKw({
        'model': 'res.users',
        'method': 'search_read',
        'args': [
          [
            ['active', '=', true],
            ['share', '=', false],
          ],
        ],
        'kwargs': {
          'fields': ['id', 'name', 'partner_id'],
          'order': 'name asc',
        },
      });

      return List<Map<String, dynamic>>.from(
        result.map((e) => Map<String, dynamic>.from(e)),
      );
    } catch (e) {
      debugPrint('Fetch available staff service error: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> fetchAppointmentResources({
    required OdooClient client,
  }) async {
    try {
      // Inspect available fields on appointment.resource.
      final fieldsResult = await client.callKw({
        'model': 'appointment.resource',
        'method': 'fields_get',
        'args': [],
        'kwargs': {
          'attributes': ['string', 'type'],
        },
      });

      if (fieldsResult is! Map) return [];

      final availableFields = fieldsResult.keys
          .map((e) => e.toString())
          .toSet();

      final fields = [
        'id',
        'name',
        if (availableFields.contains('capacity')) 'capacity',
        if (availableFields.contains('active')) 'active',
      ];

      final domain = <dynamic>[];

      if (availableFields.contains('active')) {
        domain.add(['active', '=', true]);
      }

      final result = await client.callKw({
        'model': 'appointment.resource',
        'method': 'search_read',
        'args': [],
        'kwargs': {'domain': domain, 'fields': fields, 'order': 'name asc'},
      });

      if (result is! List) return [];

      return result
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } catch (e) {
      debugPrint('Fetch appointment resources error: $e');
      rethrow;
    }
  }

  Future<Map<int, int>> fetchTodayBookingCounts({
    // both values are int values  id:count
    required OdooClient client,
    required List<int> appointmentTypeIds,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (appointmentTypeIds.isEmpty) return {};

    final result = await client.callKw({
      'model': 'appointment.booking.line',
      'method': 'search_read',
      'args': [],
      'kwargs': {
        'domain': [
          ['appointment_type_id', 'in', appointmentTypeIds],
          ['event_start', '>=', startDate.toUtc().toString().substring(0, 19)],
          ['event_start', '<', endDate.toUtc().toString().substring(0, 19)],
        ],
        'fields': ['appointment_type_id'],
      },
    });

    final counts = <int, int>{for (final id in appointmentTypeIds) id: 0};

    if (result is! List) return counts;

    for (final item in result.whereType<Map>()) {
      final appointmentType = item['appointment_type_id'];

      if (appointmentType is List && appointmentType.isNotEmpty) {
        final typeId = appointmentType[0] as int;
        counts[typeId] = (counts[typeId] ?? 0) + 1;
      }
    }

    return counts;
  }

  // appointment sharing feature

  Future<Map<String, dynamic>?> getOrCreateInvite({
    required OdooClient client,
    required int appointmentTypeId,
  }) async {
    try {
      //  Check for an existing invite.
      final existingInvites = await fetchInvitesForAppointmentType(
        client: client,
        appointmentTypeId: appointmentTypeId,
      );

      for (final invite in existingInvites) {
        final typeIds =
            (invite['appointment_type_ids'] as List?)
                ?.whereType<int>()
                .toList() ??
            [];

        if (typeIds.length == 1 && typeIds.first == appointmentTypeId) {
          debugPrint('Matching single-type invite found. Reusing it.');
          return invite;
        }
      }

      //  Create a new invite.
      final inviteId = await client.callKw({
        'model': 'appointment.invite',
        'method': 'create',
        'args': [
          {
            'appointment_type_ids': [
              [
                6,
                0,
                [appointmentTypeId],
              ],
            ],
          },
        ],
        'kwargs': {},
      });

      //  Fetch the newly created invite.
      final result = await client.callKw({
        'model': 'appointment.invite',
        'method': 'search_read',
        'args': [],
        'kwargs': {
          'domain': [
            ['id', '=', inviteId],
          ],
          'fields': [
            'id',
            'appointment_type_ids',
            'book_url',
            'website_url',
            'website_absolute_url',
            'base_book_url',
            'short_code',
            'access_token',
          ],
        },
      });

      if (result is List && result.isNotEmpty) {
        final invite = Map<String, dynamic>.from(result.first);

        debugPrint('New invite created: $invite');

        return invite;
      }

      return null;
    } catch (e) {
      debugPrint('Get or create invite error: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> fetchInvitesForAppointmentType({
    required OdooClient client,
    required int appointmentTypeId,
  }) async {
    try {
      final result = await client.callKw({
        'model': 'appointment.invite',
        'method': 'search_read',
        'args': [],
        'kwargs': {
          'domain': [
            [
              'appointment_type_ids',
              'in',
              [appointmentTypeId],
            ],
          ],
          'fields': [
            'id',
            'appointment_type_ids',
            'book_url',
            'website_url',
            'website_absolute_url',
            'base_book_url',
            'short_code',
            'staff_user_ids',
            'resource_ids',
          ],
        },
      });

      if (result is! List) return [];

      return result
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } catch (e) {
      debugPrint('Fetch appointment invites error: $e');
      rethrow;
    }
  }

  Future<bool> updateAppointmentType({
    required OdooClient client,
    required int appointmentTypeId,
    required Map<String, dynamic> values,
  }) async {
    try {
      final result = await client.callKw({
        'model': 'appointment.type',
        'method': 'write',
        'args': [
          [appointmentTypeId],
          values,
        ],
        'kwargs': {},
      });

      if (result == true) {
        debugPrint('Appointment type updated. ID: $appointmentTypeId');
        return true;
      }

      return false;
    } catch (e) {
      debugPrint('Update appointment type error: $e');
      rethrow;
    }
  }

  Future<dynamic> setupAppointmentTemplate({
    required OdooClient client,
    required String templateKey,
  }) async {
    try {
      final result = await client.callKw({
        'model': 'appointment.type',
        'method': 'action_setup_appointment_type_template',
        'args': [templateKey],
        'kwargs': {},
      });

      return result;
    } catch (e) {
      debugPrint('Setup appointment template error: $e');
      rethrow;
    }
  }

  Future<int> createUniqueSlot({
    required OdooClient client,
    required int appointmentTypeId,
    required UniqueSlotModel slot,
  }) async {
    try {
      String odooDatetime(DateTime date) {
        return '${date.year.toString().padLeft(4, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')} '
            '${date.hour.toString().padLeft(2, '0')}:'
            '${date.minute.toString().padLeft(2, '0')}:'
            '${date.second.toString().padLeft(2, '0')}';
      }

      final values = {
        'appointment_type_id': appointmentTypeId,
        'start_datetime': odooDatetime(slot.start),
        'end_datetime': odooDatetime(slot.end),
        'slot_type': 'unique',
        'allday': false,
      };

      final result = await client.callKw({
        'model': 'appointment.slot',
        'method': 'create',
        'args': [
          [values],
        ],
        'kwargs': {},
      });

      debugPrint('CREATE SLOT RAW RESPONSE: $result');

      if (result is List && result.isNotEmpty) {
        return result.first as int;
      }

      if (result is int) {
        return result;
      }

      throw Exception('Unexpected slot creation response: $result');
    } catch (e) {
      debugPrint('Create unique slot error: $e');
      rethrow;
    }
  }

  Future<bool> updateUniqueSlot({
    required OdooClient client,
    required int slotId,
    required UniqueSlotModel slot,
  }) async {
    try {
      String odooDatetime(DateTime date) {
        return '${date.year.toString().padLeft(4, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')} '
            '${date.hour.toString().padLeft(2, '0')}:'
            '${date.minute.toString().padLeft(2, '0')}:'
            '${date.second.toString().padLeft(2, '0')}';
      }

      final result = await client.callKw({
        'model': 'appointment.slot',
        'method': 'write',
        'args': [
          [slotId],
          {
            'start_datetime': odooDatetime(slot.start),
            'end_datetime': odooDatetime(slot.end),
          },
        ],
        'kwargs': {},
      });

      debugPrint('UPDATE SLOT RESPONSE: $result');

      return result == true;
    } catch (e) {
      debugPrint('UPDATE UNIQUE SLOT ERROR: $e');
      rethrow;
    }
  }

  Future<bool> deleteUniqueSlots({
    required OdooClient client,
    required List<int> slotIds,
  }) async {
    if (slotIds.isEmpty) return true;

    try {
      final result = await client.callKw({
        'model': 'appointment.slot',
        'method': 'unlink',
        'args': [slotIds],
        'kwargs': {},
      });

      debugPrint('DELETE SLOTS RESPONSE: $result');

      return result == true;
    } catch (e) {
      debugPrint('DELETE UNIQUE SLOTS ERROR: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> actionEditCustomSlots({
    required OdooClient client,
    required int appointmentTypeId,
  }) async {
    try {
      final result = await client.callKw({
        'model': 'appointment.type',
        'method': 'action_edit_custom_slots',
        'args': [
          [appointmentTypeId],
        ],
        'kwargs': {
          'context': {
            'lang': 'en_US',
            'tz': 'Asia/Kolkata',
            'uid': 2,
            'allowed_company_ids': [1],
          },
        },
      });

      debugPrint('CUSTOM SLOT ACTION RESULT: $result');

      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }

      throw Exception('Unexpected custom slot action response: $result');
    } catch (e) {
      debugPrint('Action edit custom slots error: $e');
      rethrow;
    }
  }

  // temporary
  // Future<void> inspectWeeklySlotFields({
  //   required OdooClient client,
  //   required List<int> slotIds,
  // }) async {
  //   if (slotIds.isEmpty) return;
  //
  //   final result = await client.callKw({
  //     'model': 'appointment.slot',
  //     'method': 'read',
  //     'args': [slotIds],
  //     'kwargs': {},
  //   });
  //
  //   debugPrint('WEEKLY SLOT RECORDS: $result');
  // }

}

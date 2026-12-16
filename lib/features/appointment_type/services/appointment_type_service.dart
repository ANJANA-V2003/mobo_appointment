import 'package:flutter/widgets.dart';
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
}

import 'package:flutter/foundation.dart';
import 'package:odoo_rpc/odoo_rpc.dart';
import 'package:intl/intl.dart';

class AppointmentRescheduleService {
  Future<Map<String, dynamic>> fetchAvailabilityData({
    required OdooClient client,
    required int appointmentTypeId,
    required String askedMonth,
    required String timezone,
    int? staffUserId,
    int? resourceSelectedId,
    int askedCapacity = 1,
  }) async {
    try {
      final params = <String, dynamic>{
        'asked_month': [
          int.parse(askedMonth.split('-')[1]),
          int.parse(askedMonth.split('-')[0]),
        ],
        'timezone': timezone,
        'asked_capacity': askedCapacity,
      };

      if (staffUserId != null) {
        params['staff_user_id'] = staffUserId;
      }

      if (resourceSelectedId != null) {
        params['resource_selected_id'] = resourceSelectedId;
      }

      debugPrint(
        'Fetching availability for appointment type: $appointmentTypeId',
      );
      debugPrint('Selected month: $askedMonth');

      final result = await client.callRPC(
        '/appointment/$appointmentTypeId/get_availability_data', //controller route
        'call',
        params,
      );

      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }

      throw Exception('Invalid availability response from Odoo');
    } catch (e) {
      debugPrint('Fetch availability error: $e');
      rethrow;
    }
  }
  Future<List<Map<String, dynamic>>> fetchAvailableStaff({
    required OdooClient client,
    required List<int> staffIds,
  }) async {
    if (staffIds.isEmpty) return [];

    try {
      final result = await client.callKw({
        'model': 'res.users',
        'method': 'search_read',
        'args': [],
        'kwargs': {
          'domain': [
            ['id', 'in', staffIds],
          ],
          'fields': ['id', 'name'],
        },
      });

      return List<Map<String, dynamic>>.from(result);


    } catch (e) {
      debugPrint('Fetch available staff error: $e');
      rethrow;
    }
  }


  Future<void> rescheduleAppointment({
    required OdooClient client,
    required int eventId,
    required DateTime start,
    required DateTime stop,
    required int staffId,
  }) async {

    // 1. Get the current event's assigned staff and attendees.
    final eventResult = await client.callKw({
      'model': 'calendar.event',
      'method': 'read',
      'args': [
        [eventId],
      ],
      'kwargs': {
        'fields': ['user_id', 'partner_ids'],
      },
    });

    if (eventResult.isEmpty) {
      throw Exception('Appointment not found');
    }

    final event = eventResult[0];

    final currentUser = event['user_id'];
    final currentStaffId =
    currentUser is List ? currentUser[0] as int : null;

    final currentPartnerIds =
    List<int>.from(event['partner_ids'] ?? []);

    // 2. Get the previous staff member's partner ID.
    int? previousStaffPartnerId;

    if (currentStaffId != null) {
      final previousStaffResult = await client.callKw({
        'model': 'res.users',
        'method': 'read',
        'args': [
          [currentStaffId],
        ],
        'kwargs': {
          'fields': ['partner_id'],
        },
      });

      if (previousStaffResult.isNotEmpty) {
        final partner = previousStaffResult[0]['partner_id'];

        if (partner is List && partner.isNotEmpty) {
          previousStaffPartnerId = partner[0] as int;
        }
      }
    }

    // 3. Get the newly selected staff member's partner ID.
    final newStaffResult = await client.callKw({
      'model': 'res.users',
      'method': 'read',
      'args': [
        [staffId],
      ],
      'kwargs': {
        'fields': ['partner_id'],
      },
    });

    if (newStaffResult.isEmpty) {
      throw Exception('Selected staff member not found');
    }

    final newPartner = newStaffResult[0]['partner_id'];

    if (newPartner is! List || newPartner.isEmpty) {
      throw Exception('Selected staff has no partner record');
    }

    final newStaffPartnerId = newPartner[0] as int;

    // 4. Remove the previous staff, preserving other attendees.
    final updatedPartnerIds = currentPartnerIds
        .where((id) => id != previousStaffPartnerId)
        .toList();

    // Add the new staff member if not already present.
    if (!updatedPartnerIds.contains(newStaffPartnerId)) {
      updatedPartnerIds.add(newStaffPartnerId);
    }

    // 5. Update the existing calendar event.
    await client.callKw({
      'model': 'calendar.event',
      'method': 'write',
      'args': [
        [eventId],
        {
          // 'start': DateFormat('yyyy-MM-dd HH:mm:ss').format(start),
          // 'stop': DateFormat('yyyy-MM-dd HH:mm:ss').format(stop),
          'start': DateFormat('yyyy-MM-dd HH:mm:ss')
              .format(start.toUtc()),

          'stop': DateFormat('yyyy-MM-dd HH:mm:ss')
              .format(stop.toUtc()),
          'user_id': staffId,
          'partner_ids': [
            [6, 0, updatedPartnerIds],
          ],
        },
      ],
      'kwargs': {},
    });
  }

  Future<List<int>> fetchAssignedStaffIds({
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
        'fields': ['staff_user_ids'],
      },
    });

    if (result is List && result.isNotEmpty) {
      final staffIds = result[0]['staff_user_ids'] as List;

      return staffIds.map((id) => id as int).toList();
    }

    return [];
  }
}

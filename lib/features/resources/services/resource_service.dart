import 'package:flutter/widgets.dart';
import 'package:mobo_appointment_project/features/resources/models/resource_booking_model.dart';
import 'package:mobo_appointment_project/features/resources/models/resource_time_line_model.dart';
import 'package:mobo_appointment_project/features/resources/models/resource_working_hour_model.dart';
import 'package:odoo_rpc/odoo_rpc.dart';
import '../models/resource_model.dart';

class ResourceService {
  Future<List<ResourceModel>> fetchResources({
    required OdooClient client,
  }) async {
    try {
      final result = await client.callKw({
        'model': 'appointment.resource',
        'method': 'search_read',
        'args': [],
        'kwargs': {
          'domain': [
            ['active', '=', true],
          ],
          'fields': [
            'id',
            'name',
            'capacity',
            'active',
            'resource_calendar_id',
          ],
          'order': 'name asc',
        },
      });

      if (result is! List || result.isEmpty) {
        return [];
      }

      return result
          .whereType<Map>()
          .map(
            (item) => ResourceModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } catch (e) {
      debugPrint('Fetch resources error: $e');
      rethrow;
    }
  }

  Future<List<ResourceBookingModel>> fetchTodayResourceBookings({
    required OdooClient client,
    required List<int> resourceIds,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (resourceIds.isEmpty) return [];

    try {
      final result = await client.callKw({
        'model': 'appointment.booking.line',
        'method': 'search_read',
        'args': [],
        'kwargs': {
          'domain': [
            ['appointment_resource_id', 'in', resourceIds],
            ['event_start', '<', endDate.toUtc().toString().substring(0, 19)],
            ['event_stop', '>', startDate.toUtc().toString().substring(0, 19)],
          ],
          'fields': [
            'id',
            'appointment_resource_id',
            'event_start',
            'event_stop',
            'capacity_reserved',
            'capacity_used',
          ],
          'order': 'event_start asc',
        },
      });
      // debugPrint('RESOURCE BOOKING DATA: $result');

      if (result is! List || result.isEmpty) {
        return [];
      }

      return result
          .whereType<Map>()
          .map(
            (item) =>
                ResourceBookingModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } catch (e) {
      debugPrint('Fetch resource bookings error: $e');
      rethrow;
    }
  }

  List<ResourceTimelineModel> generateResourceTimeline({
    required ResourceModel resource,
    required List<ResourceBookingModel> bookings,
    required List<ResourceWorkingHourModel> workingHours,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final dayOfWeek = startDate.weekday - 1;

    final todayWorkingHours =
        workingHours.where((hour) => hour.dayOfWeek == dayOfWeek).toList()
          ..sort((a, b) => a.hourFrom.compareTo(b.hourFrom));

    final resourceBookings = bookings.where((booking) {
      return booking.resourceId == resource.id;
    }).toList();

    final timeline = <ResourceTimelineModel>[];

    for (final period in todayWorkingHours) {
      final periodStart = DateTime(
        startDate.year,
        startDate.month,
        startDate.day,
      ).add(Duration(minutes: (period.hourFrom * 60).round()));

      final periodEnd = DateTime(
        startDate.year,
        startDate.month,
        startDate.day,
      ).add(Duration(minutes: (period.hourTo * 60).round()));

      DateTime slotStart = periodStart;

      while (slotStart.isBefore(periodEnd)) {
        final slotEnd = slotStart.add(const Duration(hours: 1));
        final actualSlotEnd = slotEnd.isAfter(periodEnd) ? periodEnd : slotEnd;

        final bookedCapacity = resourceBookings
            .where((booking) {
              return booking.start.isBefore(actualSlotEnd) &&
                  booking.end.isAfter(slotStart);
            })
            .fold<int>(0, (total, booking) => total + booking.capacityReserved);

        timeline.add(
          ResourceTimelineModel(
            start: slotStart,
            end: actualSlotEnd,
            bookedCapacity: bookedCapacity,
            totalCapacity: resource.capacity,
          ),
        );

        slotStart = actualSlotEnd;
      }
    }

    return timeline;
  }

  Future<List<ResourceWorkingHourModel>> fetchResourceWorkingHours({
    required OdooClient client,
    required int calendarId,
  }) async {
    try {
      final result = await client.callKw({
        'model': 'resource.calendar.attendance',
        'method': 'search_read',
        'args': [],
        'kwargs': {
          'domain': [
            ['calendar_id', '=', calendarId],
          ],
          'fields': ['id', 'dayofweek', 'hour_from', 'hour_to'],
          'order': 'dayofweek asc, hour_from asc',
        },
      });

      // debugPrint('WORKING HOURS CALENDAR $calendarId: $result');

      if (result is! List || result.isEmpty) {
        return [];
      }

      return result
          .whereType<Map>()
          .map(
            (item) => ResourceWorkingHourModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList();
    } catch (e) {
      debugPrint('Fetch resource working hours error: $e');
      rethrow;
    }
  }
}

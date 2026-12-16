import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/features/resources/models/resource_time_line_model.dart';
import 'package:mobo_appointment_project/features/resources/models/resource_working_hour_model.dart';
import 'package:odoo_rpc/odoo_rpc.dart';

import '../models/resource_model.dart';
import '../models/resource_booking_model.dart';
import '../services/resource_service.dart';

class ResourceProvider extends ChangeNotifier {
  final ResourceService _resourceService = ResourceService();

  List<ResourceModel> resources = [];
  List<ResourceBookingModel> bookings = [];
  Map<int, List<ResourceTimelineModel>> timelines = {};
  Map<int, List<ResourceWorkingHourModel>> workingHours = {};

  bool isLoading = false;

  Set<int> assignedResourceIds = {};
  Map<int, List<String>> resourceAppointmentTypes = {};

  Future<void> fetchAssignedResourceIds({
    required OdooClient client,
  }) async {
    final result = await client.callKw({
      'model': 'appointment.type',
      'method': 'search_read',
      'args': [[]],
      'kwargs': {
        'fields': ['resource_ids'],
      },
    });

    assignedResourceIds = {};

    for (final item in result) {
      final resourceIds = item['resource_ids'] as List? ?? [];

      assignedResourceIds.addAll(
        resourceIds.map((id) => id as int),
      );
    }
  }

  Future<void> fetchResourceAppointmentTypes({
    required OdooClient client,
  }) async {
    final result = await client.callKw({
      'model': 'appointment.type',
      'method': 'search_read',
      'args': [[]],
      'kwargs': {
        'fields': ['id', 'name', 'resource_ids'],
      },
    });

    resourceAppointmentTypes = {};

    for (final item in result) {
      final name = item['name']?.toString() ?? '';
      final resourceIds = item['resource_ids'] as List? ?? [];

      for (final resourceId in resourceIds) {
        final id = resourceId as int;

        resourceAppointmentTypes.putIfAbsent(id, () => []);

        if (!resourceAppointmentTypes[id]!.contains(name)) {
          resourceAppointmentTypes[id]!.add(name);
        }
      }
    }
  }

  Future<void> fetchResourceAvailability({required OdooClient client}) async {
    isLoading = true;
    notifyListeners();

    try {
      final today = DateTime.now();

      final startDate = DateTime(today.year, today.month, today.day);
      final endDate = startDate.add(const Duration(days: 1));

      resources = await _resourceService.fetchResources(client: client);

      await fetchAssignedResourceIds(client: client);
      await fetchResourceAppointmentTypes(client: client);

      // fetch working hours for each resource
      workingHours = {};

      for (final resource in resources) {
        if (resource.calendarId == null) continue;

        workingHours[resource.id] = await _resourceService
            .fetchResourceWorkingHours(
              client: client,
              calendarId: resource.calendarId!,
            );
      }

      bookings = await _resourceService.fetchTodayResourceBookings(
        client: client,
        resourceIds: resources.map((resource) => resource.id).toList(),
        startDate: startDate,
        endDate: endDate,
      );

      timelines = {
        for (final resource in resources)
          resource.id: _resourceService.generateResourceTimeline(
            resource: resource,
            bookings: bookings,
            startDate: startDate,
            endDate: endDate,
            workingHours: workingHours[resource.id] ?? [],
          ),
      };

    } catch (e) {
      debugPrint('Fetch resource availability error: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}

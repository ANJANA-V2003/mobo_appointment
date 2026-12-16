
import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_type_model.dart';
import 'package:odoo_rpc/odoo_rpc.dart';

import '../services/appointment_type_service.dart';

class AppointmentTypeProvider extends ChangeNotifier {
  final AppointmentTypeService _service = AppointmentTypeService();

  List<AppointmentTypeModel> _appointmentTypes = [];

  bool _isLoading = false;
  String? _error;

  List<AppointmentTypeModel> get appointmentTypes => _appointmentTypes;

  bool get isLoading => _isLoading;

  String? get error => _error;

  Map<int, String> _staffNames = {};

  Map<int, String> get staffNames => _staffNames;

  Map<int, int> _todayBookingCounts = {};

  Map<int, int> get todayBookingCounts => _todayBookingCounts;

  Future<void> fetchAppointmentTypes({
    required OdooClient client,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _service.fetchAppointmentTypes(
        client: client,
      );

      _appointmentTypes = result
          .map((item) => AppointmentTypeModel.fromJson(item))
          .toList();

// Collect unique staff IDs from all appointment types.
      final staffIds = _appointmentTypes
          .expand((type) => type.staffIds)
          .toSet()
          .toList();

// Fetch all staff details in one request.
      final staffResult = await _service.fetchStaffUsers(
        client: client,
        staffIds: staffIds,
      );

// Store staff ID and name.
      _staffNames = {
        for (final staff in staffResult)
          staff['id'] as int: staff['name']?.toString() ?? '',
      };

      final now = DateTime.now();

      final startDate = DateTime(now.year, now.month, now.day);
      final endDate = startDate.add(const Duration(days: 1));

      _todayBookingCounts = await _service.fetchTodayBookingCounts(
        client: client,
        appointmentTypeIds: _appointmentTypes.map((type) => type.id).toList(),
        startDate: startDate,
        endDate: endDate,
      );
    } catch (e) {
      _error = e.toString();
      debugPrint('Appointment type provider error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}


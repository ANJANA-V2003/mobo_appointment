
import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_booking_model.dart';
import 'package:odoo_rpc/odoo_rpc.dart';

import '../models/appointment_report_model.dart';
import '../services/reporting_service.dart';

class ReportingProvider extends ChangeNotifier {
  final ReportingService _service = ReportingService();

  AppointmentReportSummary? _summary;

  List<AppointmentReportModel> _typeReports = [];
  List<AppointmentReportModel> _staffReports = [];
  // List<AppointmentReportModel> _dailyReports = [];
  List<AppointmentReportModel> _noShowTrend = [];
  List<Map<String, dynamic>> _appointments = [];


  bool _isLoading = false;
  String? _errorMessage;

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();

  AppointmentReportSummary? get summary => _summary;

  List<AppointmentReportModel> get typeReports => _typeReports;
  List<AppointmentReportModel> get staffReports => _staffReports;
  // List<AppointmentReportModel> get dailyReports => _dailyReports;
  List<AppointmentReportModel> get noShowTrend => _noShowTrend;
  List<Map<String, dynamic>> get appointments => _appointments;


  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;

  Future<void> loadReports({
    required OdooClient client,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (endDate.isBefore(startDate)) {
      _errorMessage = 'End date cannot be before start date.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;

    _startDate = startDate;
    _endDate = endDate;

    notifyListeners();

    try {
      final appointments = await _service.fetchReportAppointments(
        client: client,
        startDate: startDate,
        endDate: endDate,
      );
      _appointments = appointments; // save appointments.

      _summary = _service.buildSummary(appointments);

      _typeReports = _service.groupByAppointmentType(appointments);

      _staffReports = _service.groupByStaff(appointments);

      _noShowTrend = _service.groupNoShowTrend(appointments);


      // _dailyReports = _service.groupByDay(appointments);
    } catch (e) {
      _errorMessage = 'Failed to load reports: $e';

      _summary = null;
      _typeReports = [];
      _staffReports = [];
      // _dailyReports = [];
      _noShowTrend = [];
      _appointments=[];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<Map<String, dynamic>> getBookingsForGroup({
    required String field,
    required int? groupId,
  }) {
    if (groupId == null) return [];

    return _appointments.where((appointment) {
      final relation = appointment[field];

      int? id;

      if (relation is List && relation.isNotEmpty) {
        id = int.tryParse(relation[0].toString());
      } else if (relation is int) {
        id = relation;
      }

      return id == groupId;
    }).toList();
  }

  int? _getRelationId(dynamic value) {
    if (value is List && value.isNotEmpty) {
      return int.tryParse(value[0].toString());
    }

    if (value is int) return value;

    return null;
  }

  String _getRelationName(dynamic value) {
    if (value is List && value.length > 1) {
      return value[1].toString();
    }

    return '';
  }

  List<AppointmentBookingModel> getBookingModelsForGroup({
    required String field,
    required int? groupId,
  }) {
    final records = getBookingsForGroup(
      field: field,
      groupId: groupId,
    );

    return records.map((record) {
      return AppointmentBookingModel.fromJson({
        'id': record['id'],
        'customerId': null,
        'customerName': '',
        'customerPhone': '',
        'customerEmail': '',
        'appointmentTypeId': _getRelationId(
          record['appointment_type_id'],
        ),
        'appointmentTypeName': _getRelationName(
          record['appointment_type_id'],
        ),
        'staffId': _getRelationId(record['user_id']),
        'staffName': _getRelationName(record['user_id']),
        'resourceId': null,
        'resourceName': '',
        'startDateTime': record['start'],
        'endDateTime': record['stop'],
        'status': record['appointment_status'] ?? '',
        'accessToken': '',
      });
    }).toList();
  }

  void clearReports() {
    _summary = null;
    _typeReports = [];
    _staffReports = [];
    _noShowTrend = [];
    _appointments = [];
    _errorMessage = null;

    notifyListeners();
  }
}



import 'package:flutter/widgets.dart';
import 'package:odoo_rpc/odoo_rpc.dart';

import '../models/appointment_report_model.dart';

class ReportingService {
  // Fetch all appointments within the selected date range.

  Future<List<Map<String, dynamic>>> fetchReportAppointments({
    required OdooClient client,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    // Include the selected end date.
    final endExclusive = DateTime(
      endDate.year,
      endDate.month,
      endDate.day + 1,
    );

    final domain = [
      ['start', '<', _toOdooDateTime(endExclusive)],
      ['stop', '>', _toOdooDateTime(startDate)],
      ['appointment_type_id', '!=', false],
    ];

    const pageSize = 500;
    var offset = 0;

    final allAppointments = <Map<String, dynamic>>[];

    // Fetch all appointments.
    while (true) {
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
            'appointment_type_id',
            'user_id',
            'appointment_status',
            'active',
            'partner_ids',
            'description',
            'videocall_location',
            'access_token'
          ],
          'order': 'start asc, id asc',
          'limit': pageSize,
          'offset': offset,
          'context': {'active_test': false},
        },
      });

      if (result is! List || result.isEmpty) {
        break;
      }

      final records = result
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      allAppointments.addAll(records);

      if (result.length < pageSize) {
        break;
      }

      offset += pageSize;
    }

    // Exclude cancelled and inactive appointments.
    final filteredAppointments = allAppointments.where((appointment) {
      final status = (appointment['appointment_status'] ?? '')
          .toString()
          .toLowerCase();

      final active = appointment['active'];

      return status != 'cancelled' && active != false;
    }).toList();

    debugPrint('Total fetched: ${allAppointments.length}');
    debugPrint('Total after filtering: ${filteredAppointments.length}');

    return filteredAppointments;
  }

  // Calculate overall report summary.
  AppointmentReportSummary buildSummary(
      List<Map<String, dynamic>> appointments,
      ) {
    var totalDuration = 0;
    var noShowCount = 0;

    for (final appointment in appointments) {
      totalDuration += _getDurationMinutes(appointment);

      if (_isNoShow(appointment)) {
        noShowCount++;
      }
    }

    return AppointmentReportSummary(
      totalBookings: appointments.length,
      totalNoShows: noShowCount,
      totalDurationMinutes: totalDuration,
    );
  }

  // Group appointments by appointment type.
  List<AppointmentReportModel> groupByAppointmentType(
      List<Map<String, dynamic>> appointments,
      ) {
    return _groupAppointments(
      appointments,
      field: 'appointment_type_id',
    );
  }

  // Group appointments by staff member.
  List<AppointmentReportModel> groupByStaff(
      List<Map<String, dynamic>> appointments,
      ) {
    return _groupAppointments(
      appointments,
      field: 'user_id',
    );
  }


  List<AppointmentReportModel> groupNoShowTrend(
      List<Map<String, dynamic>> appointments,
      ) {
    final grouped = <String, List<Map<String, dynamic>>>{};

    for (final appointment in appointments) {
      final start = _parseOdooDateTime(appointment['start']);

      if (start == null) continue;

      final dateKey =
          '${start.year}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}';

      grouped.putIfAbsent(dateKey, () => []);
      grouped[dateKey]!.add(appointment);
    }

    final reports = <AppointmentReportModel>[];

    grouped.forEach((dateKey, records) {
      final date = DateTime.parse(dateKey);

      reports.add(
        _createReport(
          groupId: null,
          groupName: dateKey,
          appointments: records,
          periodDate: date,
        ),
      );
    });

    reports.sort((a, b) => a.periodDate!.compareTo(b.periodDate!));

    return reports;
  }

  // Common grouping logic for type and staff.
  List<AppointmentReportModel> _groupAppointments(
      List<Map<String, dynamic>> appointments, {
        required String field,
      }) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    final groupIds = <String, int?>{};
    final groupNames = <String, String>{};

    for (final appointment in appointments) {
      final relation = appointment[field];

      final id = _getMany2oneId(relation);
      final name = _getMany2oneName(relation);

      final key = id?.toString() ?? 'unknown';

      grouped.putIfAbsent(key, () => []);
      grouped[key]!.add(appointment);

      groupIds[key] = id;
      groupNames[key] = name;
    }

    final reports = <AppointmentReportModel>[];

    grouped.forEach((key, records) {
      reports.add(
        _createReport(
          groupId: groupIds[key],
          groupName: groupNames[key] ?? 'Unknown',
          appointments: records,
        ),
      );
    });

    return reports;
  }

  // Create one report row from a group of appointments.
  AppointmentReportModel _createReport({
    required int? groupId,
    required String groupName,
    required List<Map<String, dynamic>> appointments,
    DateTime? periodDate,
  }) {
    var duration = 0;
    var noShows = 0;

    for (final appointment in appointments) {
      duration += _getDurationMinutes(appointment);

      if (_isNoShow(appointment)) {
        noShows++;
      }
    }

    return AppointmentReportModel(
      groupId: groupId,
      groupName: groupName,
      bookingCount: appointments.length,
      noShowCount: noShows,
      totalDurationMinutes: duration,
      periodDate: periodDate,
    );
  }

  // Check whether an appointment is a no-show.
  bool _isNoShow(Map<String, dynamic> appointment) {
    return (appointment['appointment_status'] ?? '')
        .toString()
        .toLowerCase() ==
        'no_show';
  }

  // Calculate appointment duration in minutes.
  int _getDurationMinutes(Map<String, dynamic> appointment) {
    final start = _parseOdooDateTime(appointment['start']);
    final stop = _parseOdooDateTime(appointment['stop']);

    if (start == null || stop == null || !stop.isAfter(start)) {
      return 0;
    }

    return stop.difference(start).inMinutes;
  }

  // Convert an Odoo many2one value into its ID.
  int? _getMany2oneId(dynamic value) {
    if (value is List && value.isNotEmpty) {
      return int.tryParse(value[0].toString());
    }

    if (value is int) {
      return value;
    }

    return null;
  }

  // Convert an Odoo many2one value into its display name.
  String _getMany2oneName(dynamic value) {
    if (value is List && value.length > 1) {
      return value[1].toString();
    }

    return 'Unknown';
  }

  // Parse Odoo datetime strings as UTC.
  DateTime? _parseOdooDateTime(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return null;
    }

    try {
      var dateString = value.toString().replaceFirst(' ', 'T');

      // Odoo commonly returns UTC datetimes without a timezone suffix.
      final hasTimezone = dateString.endsWith('Z') ||
          RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(dateString);

      if (!hasTimezone) {
        dateString += 'Z';
      }

      return DateTime.parse(dateString).toUtc();
    } catch (_) {
      return null;
    }
  }

  // Format DateTime for Odoo RPC.
  String _toOdooDateTime(DateTime date) {
    return date.toUtc().toString().substring(0, 19);
  }
}


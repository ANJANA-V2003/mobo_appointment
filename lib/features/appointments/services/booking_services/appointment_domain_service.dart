import 'package:flutter/widgets.dart';

class AppointmentDomainService {
  List<dynamic> buildDateDomain({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);

    final endExclusive = DateTime(endDate.year, endDate.month, endDate.day + 1);
    debugPrint('Calculated start: $start');
    debugPrint('Calculated end: $endExclusive');
    return [
      ['event_start', '>=', _formatOdooDate(start)],
      ['event_start', '<', _formatOdooDate(endExclusive)],
    ];
  }

  //for calendar.event model
  List<dynamic> buildEventDateDomain({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    // Start of the selected start date
    final start = DateTime(startDate.year, startDate.month, startDate.day);

    // Start of the day after the selected end date
    final endExclusive = DateTime(endDate.year, endDate.month, endDate.day + 1);

    return [
      ['start', '<', _formatOdooDate(endExclusive)],
      ['stop', '>', _formatOdooDate(start)],
    ];
  }

  String _formatOdooDate(DateTime date) {
    final utcDate = date.toUtc();

    return '${utcDate.year.toString().padLeft(4, '0')}-'
        '${utcDate.month.toString().padLeft(2, '0')}-'
        '${utcDate.day.toString().padLeft(2, '0')} '
        '${utcDate.hour.toString().padLeft(2, '0')}:'
        '${utcDate.minute.toString().padLeft(2, '0')}:'
        '${utcDate.second.toString().padLeft(2, '0')}';
  }

  List<dynamic> buildStatusDomain(Set<String> statuses) {
    if (statuses.isEmpty) return [];

    const cancelled = 'cancelled';

    final otherStatuses = statuses
        .where((status) => status != cancelled)
        .toList();

    final domain = <dynamic>[
      ['appointment_type_id', '!=', false],
    ];

    if (otherStatuses.isEmpty) {
      domain.addAll([
        ['appointment_status', '=', cancelled],
        ['active', '=', false],
      ]);
    } else if (statuses.contains(cancelled)) {
      domain.addAll([
        '|',
        '&',
        ['appointment_status', '=', cancelled],
        ['active', '=', false],
        ['appointment_status', 'in', otherStatuses],
      ]);
    } else {
      domain.add(['appointment_status', 'in', otherStatuses]);
    }

    return domain;
  }

  // This combines date and status conditions into one Odoo domain.
  List<dynamic> buildEventDomain({
    required DateTime startDate,
    required DateTime endDate,
    Set<String> statuses = const {},
  }) {
    return [
      ...buildEventDateDomain(startDate: startDate, endDate: endDate),
      ...buildStatusDomain(statuses),
    ];
  }
}

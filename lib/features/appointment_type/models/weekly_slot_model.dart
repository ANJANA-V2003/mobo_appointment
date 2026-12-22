class WeeklySlotModel {
  final int id;
  final int weekday;
  final double startHour;
  final double endHour;
  final bool allDay;

  const WeeklySlotModel({
    required this.id,
    required this.weekday,
    required this.startHour,
    required this.endHour,
    required this.allDay,
  });

  factory WeeklySlotModel.fromJson(Map<String, dynamic> json) {
    double readNumber(dynamic value, String field) {
      if (value is num) return value.toDouble();

      if (value is String) {
        final parsed = double.tryParse(value);
        if (parsed != null) return parsed;
      }

      throw FormatException('Invalid $field: $value');
    }

    return WeeklySlotModel(
      id: json['id'] as int,
      weekday: readNumber(json['weekday'], 'weekday').toInt(),
      startHour: readNumber(json['start_hour'], 'start_hour'),
      endHour: readNumber(json['end_hour'], 'end_hour'),
      allDay: json['allday'] == true,
    );
  }

  String get dayName {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    if (weekday < 1 || weekday > 7) {
      return 'Unknown';
    }

    return days[weekday - 1];
  }

  String formatHour(double hour) {
    final totalMinutes = (hour * 60).round();
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    final period = hours % 24 < 12 ? 'AM' : 'PM';
    final displayHour = hours % 12 == 0 ? 12 : hours % 12;

    return '$displayHour:${minutes.toString().padLeft(2, '0')} $period';
  }

  String get timeRange {
    if (allDay) return 'All day';

    return '${formatHour(startHour)} - ${formatHour(endHour)}';
  }
}


class AppointmentReportModel {  //Represents an individual row, such as Tennis, Marc Demo, or a particular date.
  final int? groupId;
  final String groupName;

  final int bookingCount;
  final int noShowCount;
  final int totalDurationMinutes;

  final DateTime? periodDate;

  AppointmentReportModel({
    this.groupId,
    required this.groupName,
    required this.bookingCount,
    required this.noShowCount,
    required this.totalDurationMinutes,
    this.periodDate,
  });

  double get noShowRate {
    if (bookingCount == 0) return 0;

    return (noShowCount / bookingCount) * 100;
  }

  double get totalDurationHours {
    return totalDurationMinutes / 60;
  }
}

class AppointmentReportSummary { // - Represents overall totals for the selected report.
  final int totalBookings;
  final int totalNoShows;
  final int totalDurationMinutes;

  AppointmentReportSummary({
    required this.totalBookings,
    required this.totalNoShows,
    required this.totalDurationMinutes,
  });

  double get noShowRate {
    if (totalBookings == 0) return 0;

    return (totalNoShows / totalBookings) * 100;
  }

  double get totalDurationHours {
    return totalDurationMinutes / 60;
  }
}


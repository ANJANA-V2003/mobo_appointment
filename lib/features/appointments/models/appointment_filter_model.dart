
enum AppointmentGroupBy {
  none,
  day,
  status,
  type,
  staff,
  // resource,
}

extension AppointmentGroupByLabel on AppointmentGroupBy {
  String get label {
    switch (this) {
      case AppointmentGroupBy.none:
        return 'None';
      case AppointmentGroupBy.day:
        return 'Day';
      case AppointmentGroupBy.status:
        return 'Status';
      case AppointmentGroupBy.type:
        return 'Appointment Type';
      case AppointmentGroupBy.staff:
        return 'Staff';
      // case AppointmentGroupBy.resource:
      //   return 'Resource';
    }
  }
}

extension AppointmentGroupByDescription on AppointmentGroupBy {
  String get description {
    switch (this) {
      case AppointmentGroupBy.none:
        return 'Display as a simple list';
      case AppointmentGroupBy.day:
        return 'Group by day';
      case AppointmentGroupBy.status:
        return 'Group by status';
      case AppointmentGroupBy.type:
        return 'Group by appointment types';
      case AppointmentGroupBy.staff:
        return 'Group by staff';
      // case AppointmentGroupBy.resource:
      //   return 'Group by resources';
    }
  }
}



class AppointmentFilterOption {
  final int id;
  final String name;



  const AppointmentFilterOption({
    required this.id,
    required this.name,
  });
}

class AppointmentFilterModel {
  final DateTime? startDate;
  final DateTime? endDate;

  final Set<String> statuses;
  final Set<int> typeIds;
  final Set<int> staffIds;
  final Set<int> resourceIds;

  final AppointmentGroupBy groupBy;

  const AppointmentFilterModel({
    this.startDate,
    this.endDate,
    this.statuses = const {},
    this.typeIds = const {},
    this.staffIds = const {},
    this.resourceIds = const {},
    this.groupBy = AppointmentGroupBy.none,
  });

  AppointmentFilterModel copyWith({
    DateTime? startDate,
    DateTime? endDate,
    bool clearStartDate = false,
    bool clearEndDate = false,
    Set<String>? statuses,
    Set<int>? typeIds,
    Set<int>? staffIds,
    Set<int>? resourceIds,
    AppointmentGroupBy? groupBy,
  }) {
    return AppointmentFilterModel(
      startDate: clearStartDate ? null : startDate ?? this.startDate,
      endDate: clearEndDate ? null : endDate ?? this.endDate,
      statuses: statuses ?? this.statuses,
      typeIds: typeIds ?? this.typeIds,
      staffIds: staffIds ?? this.staffIds,
      resourceIds: resourceIds ?? this.resourceIds,
      groupBy: groupBy ?? this.groupBy,
    );
  }

  factory AppointmentFilterModel.empty() {
    return const AppointmentFilterModel();
  }
}

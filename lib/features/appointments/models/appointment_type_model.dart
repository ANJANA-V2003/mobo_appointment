class AppointmentTypeModel {
  final int id;
  final String name;
  final double duration;
  final String? location;
  final String? scheduleBasedOn;
  final String? assignmentMethod;
  final bool active;
  final List<int> resourceIds;
  final List<int> staffIds;
  final bool isPublished;

  AppointmentTypeModel({
    required this.id,
    required this.name,
    required this.duration,
    this.location,
    this.scheduleBasedOn,
    this.assignmentMethod,
    required this.active,
    required this.resourceIds,
    this.staffIds = const [],
    required this.isPublished,
  });

  factory AppointmentTypeModel.fromJson(Map<String, dynamic> json) {
    return AppointmentTypeModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      duration: (json['appointment_duration'] as num?)?.toDouble() ?? 0.0,
      location: _getString(json['location']),
      scheduleBasedOn: _getString(json['schedule_based_on']),
      assignmentMethod: _getString(json['assignment_method']),
      active: json['active'] ?? true,
      resourceIds: _getIdList(json['resource_ids']),
      staffIds: _getIdList(json['staff_user_ids']),
      isPublished: json['is_published'] == true,
    );
  }

  static List<int> _getIdList(dynamic value) {
    if (value is List) {
      return value.whereType<int>().toList();
    }
    return [];
  }

  static String? _getString(dynamic value) {
    if (value == null || value == false) {
      return null;
    }

    return value.toString();
  }
}

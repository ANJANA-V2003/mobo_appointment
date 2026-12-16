
class ResourceModel {
  final int id;
  final String name;
  final int capacity;
  final bool active;
  final int? calendarId;

  ResourceModel({
    required this.id,
    required this.name,
    required this.capacity,
    required this.active,
    this.calendarId,
  });

  factory ResourceModel.fromJson(Map<String, dynamic> json) {
    final calendar = json['resource_calendar_id'];

    return ResourceModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      capacity: (json['capacity'] ?? 0) is num
          ? (json['capacity'] ?? 0).toInt()
          : 0,
      active: json['active'] ?? false,
      calendarId: calendar is List && calendar.isNotEmpty
          ? calendar[0] as int
          : null,
    );
  }
}

class ResourceBookingModel {
  final int id;
  final int resourceId;
  final String resourceName;
  final DateTime start;
  final DateTime end;
  final int capacityReserved;
  final int capacityUsed;

  ResourceBookingModel({
    required this.id,
    required this.resourceId,
    required this.resourceName,
    required this.start,
    required this.end,
    required this.capacityReserved,
    required this.capacityUsed,
  });

  factory ResourceBookingModel.fromJson(Map<String, dynamic> json) {
    final resource = json['appointment_resource_id'];

    return ResourceBookingModel(
      id: json['id'] ?? 0,
      resourceId: resource is List ? resource[0] : 0,
      resourceName: resource is List && resource.length > 1
          ? resource[1].toString()
          : '',
      start: DateTime.parse('${json['event_start']}Z').toLocal(),
      end: DateTime.parse('${json['event_stop']}Z').toLocal(),
      capacityReserved: json['capacity_reserved'] ?? 0,
      capacityUsed: json['capacity_used'] ?? 0,

    );

  }
}

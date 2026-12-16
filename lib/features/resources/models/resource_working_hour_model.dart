
class ResourceWorkingHourModel {
  final int dayOfWeek;
  final double hourFrom;
  final double hourTo;

  ResourceWorkingHourModel({
    required this.dayOfWeek,
    required this.hourFrom,
    required this.hourTo,
  });

  factory ResourceWorkingHourModel.fromJson(
      Map<String, dynamic> json,
      ) {
    return ResourceWorkingHourModel(
      dayOfWeek: int.tryParse(
        json['dayofweek']?.toString() ?? '',
      ) ??
          0,
      hourFrom: (json['hour_from'] as num?)?.toDouble() ?? 0,
      hourTo: (json['hour_to'] as num?)?.toDouble() ?? 0,
    );
  }
}


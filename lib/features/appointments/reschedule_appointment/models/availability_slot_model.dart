class AvailableSlotModel {
  final DateTime dateTime;
  final int? staffUserId;
  final double duration;
  final String startHour;
  final bool isLongDuration;
  final dynamic availableResources;
  final String urlParameters;

  AvailableSlotModel({
    required this.dateTime,
    this.staffUserId,
    required this.duration,
    required this.startHour,
    required this.isLongDuration,
    this.availableResources,
    required this.urlParameters,
  });

  factory AvailableSlotModel.fromJson(Map<String, dynamic> json) {
    return AvailableSlotModel(
      dateTime: DateTime.parse(
        json['datetime'].toString().replaceFirst(' ', 'T'),
      ),
      staffUserId: json['staff_user_id'] as int?,
      duration: (json['slot_duration'] as num?)?.toDouble() ?? 0,
      startHour: json['start_hour']?.toString() ?? '',
      isLongDuration: json['is_long_duration'] == true,
      availableResources: json['available_resources'],
      urlParameters: json['url_parameters']?.toString() ?? '',
    );
  }
}
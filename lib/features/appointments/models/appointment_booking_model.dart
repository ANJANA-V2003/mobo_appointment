class AppointmentBookingModel {
  final int id;
  final int? customerId;
  final String customerName;
  final String customerPhone;
  final String customerEmail;
  final int? appointmentTypeId;
  final String appointmentTypeName;
  final int? staffId;
  final String staffName;
  final int? resourceId;
  final String resourceName;
  final DateTime? startDateTime;
  final DateTime? endDateTime;
  final String status;
  final List<Map<String, dynamic>> attendees;
  final List<Map<String, dynamic>> intakeAnswers;
  final List<Map<String, dynamic>> bookingLines;
  final String description;
  final String videoLink;
  final String notes;
  final String accessToken;


  const AppointmentBookingModel({
    required this.id,
    this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.customerEmail,
    this.appointmentTypeId,
    required this.appointmentTypeName,
    this.staffId,
    required this.staffName,
    this.resourceId,
    required this.resourceName,
    this.startDateTime,
    this.endDateTime,
    required this.status,
    this.attendees = const [],
    this.intakeAnswers = const [],
    this.bookingLines = const [],
    this.description = '',
    this.videoLink = '',
    this.notes='', required this.accessToken,


  });


// Display status for ui selection
  String get displayStatus {
    switch (status) {
      case 'request':
        return 'Request';

      case 'booked':
        return 'Booked';

      case 'attended':
        return 'Checked-In';

      case 'no_show':
        return 'No Show';

      case 'cancelled':
        return 'Cancelled';

      default:
        return status;
    }
  }

  int? get calendarEventId {
    for (final line in bookingLines) {
      final event = line['calendar_event_id'];

      if (event is List && event.isNotEmpty) {
        return int.tryParse(event[0].toString());
      }

      if (event is int) {
        return event;
      }

      if (event is String) {
        return int.tryParse(event);
      }
    }

    // Cancelled appointments without booking lines
    // use the calendar event ID as their model ID.
    if (bookingLines.isEmpty && status == 'cancelled') {
      return id;
    }

    return null;
  }
  // helper method added

  static List<Map<String, dynamic>> _readMapList(dynamic value) {
    if (value is! List) return [];

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  factory AppointmentBookingModel.fromJson(Map<String, dynamic> json) {
    return AppointmentBookingModel(
      id: json['id'] ?? 0,
      customerId: json['customerId'],
      customerName: json['customerName'] ?? '',
      customerPhone: json['customerPhone'] ?? '',
      customerEmail: json['customerEmail'] ?? '',
      appointmentTypeId: json['appointmentTypeId'],
      appointmentTypeName: json['appointmentTypeName'] ?? '',
      staffId: json['staffId'],
      staffName: json['staffName'] ?? '',
      resourceId: json['resourceId'],
      resourceName: json['resourceName'] ?? '',
      startDateTime: json['startDateTime'] != null
          ? DateTime.tryParse(json['startDateTime'])
          : null,
      endDateTime: json['endDateTime'] != null
          ? DateTime.tryParse(json['endDateTime'])
          : null,
      status: (json['status'] ?? json['appointment_status'] ?? '').toString(),
      // json['appointment_status']?.toString() ?? ''

      attendees: _readMapList(json['attendees']),
      intakeAnswers: _readMapList(json['intakeAnswers']),
      bookingLines: _readMapList(json['bookingLines']),
      description: json['description'] ?? '',
      videoLink: json['videoLink'] ?? '',
      notes: json['notes']??'',
      accessToken: json['accessToken']?.toString() ?? '',
    );
  }

  AppointmentBookingModel copyWith({
    String? status,
    String? accessToken,
    int? staffId,
    String? staffName,
  }) {
    return AppointmentBookingModel(
      id: id,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      customerEmail: customerEmail,
      appointmentTypeId: appointmentTypeId,
      appointmentTypeName: appointmentTypeName,
      staffId: staffId ?? this.staffId,
      staffName: staffName ?? this.staffName,
      resourceId: resourceId,
      resourceName: resourceName,
      startDateTime: startDateTime,
      endDateTime: endDateTime,
      status: status ?? this.status,
      attendees: attendees,
      intakeAnswers: intakeAnswers,
      bookingLines: bookingLines,
      description: description,
      videoLink: videoLink,
      notes: notes,
      accessToken: accessToken ?? this.accessToken,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customerId': customerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'customerEmail': customerEmail,
      'appointmentTypeId': appointmentTypeId,
      'appointmentTypeName': appointmentTypeName,
      'staffId': staffId,
      'staffName': staffName,
      'resourceId': resourceId,
      'resourceName': resourceName,
      'startDateTime': startDateTime?.toIso8601String(),
      'endDateTime': endDateTime?.toIso8601String(),
      'status': status,
      'attendees': attendees,
      'intakeAnswers': intakeAnswers,
      'bookingLines': bookingLines,
      'description': description,
      'videoLink': videoLink,
      'notes': notes,
      'accessToken': accessToken,
    };
  }
}

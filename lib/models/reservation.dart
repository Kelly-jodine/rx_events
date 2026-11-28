enum ReservationStatus {
  pending('pending'),
  confirmed('confirmed'),
  rejected('rejected'),
  cancelled('cancelled');

  const ReservationStatus(this.databaseValue);
  final String databaseValue;

  static ReservationStatus fromDatabaseValue(Object? value) =>
      values.firstWhere(
        (status) => status.databaseValue == value,
        orElse: () => throw FormatException('Unknown reservation status: $value.'),
      );
}

class Reservation {
  const Reservation({
    required this.id,
    required this.eventId,
    this.createdBy,
    required this.contactName,
    required this.contactEmail,
    this.contactPhone,
    required this.quantity,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.eventTitle,
    this.eventStartsAt,
  });

  final String id;
  final String eventId;
  final String? createdBy;
  final String contactName;
  final String contactEmail;
  final String? contactPhone;
  final int quantity;
  final ReservationStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? eventTitle;
  final DateTime? eventStartsAt;

  factory Reservation.fromJson(Map<String, Object?> json) {
    final event = json['events'];
    final eventJson = event is Map ? Map<String, Object?>.from(event) : null;
    return Reservation(
      id: _requiredText(json['id'], 'id'),
      eventId: _requiredText(json['event_id'], 'event_id'),
      createdBy: json['created_by'] as String?,
      contactName: _requiredText(json['contact_name'], 'contact_name'),
      contactEmail: _requiredText(json['contact_email'], 'contact_email'),
      contactPhone: json['contact_phone'] as String?,
      quantity: json['quantity'] as int,
      status: ReservationStatus.fromDatabaseValue(json['status']),
      createdAt: DateTime.parse(_requiredText(json['created_at'], 'created_at')),
      updatedAt: DateTime.parse(_requiredText(json['updated_at'], 'updated_at')),
      eventTitle: eventJson?['title'] as String?,
      eventStartsAt: eventJson?['starts_at'] is String
          ? DateTime.parse(eventJson!['starts_at'] as String)
          : null,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'event_id': eventId,
    'created_by': createdBy,
    'contact_name': contactName,
    'contact_email': contactEmail,
    'contact_phone': contactPhone,
    'quantity': quantity,
    'status': status.databaseValue,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };
}

String _requiredText(Object? value, String field) {
  if (value is String && value.trim().isNotEmpty) return value;
  throw FormatException('Expected a non-empty string for $field.');
}

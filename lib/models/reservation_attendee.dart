class ReservationAttendee {
  const ReservationAttendee({
    required this.id,
    required this.reservationId,
    required this.fullName,
    this.email,
    this.phone,
    this.checkedInAt,
    this.reservation,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String reservationId;
  final String fullName;
  final String? email;
  final String? phone;
  final DateTime? checkedInAt;
  final Map<String, Object?>? reservation;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory ReservationAttendee.fromJson(Map<String, Object?> json) {
    final joined = json['event_reservations'];
    return ReservationAttendee(
      id: json['id'] as String,
      reservationId: json['reservation_id'] as String,
      fullName: json['full_name'] as String,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      checkedInAt: json['checked_in_at'] is String
          ? DateTime.parse(json['checked_in_at'] as String)
          : null,
      reservation: joined is Map ? Map<String, Object?>.from(joined) : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'reservation_id': reservationId,
    'full_name': fullName,
    'email': email,
    'phone': phone,
    'checked_in_at': checkedInAt?.toUtc().toIso8601String(),
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };
}

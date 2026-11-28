import 'package:flutter_test/flutter_test.dart';
import 'package:rx_events/models/reservation_attendee.dart';

void main() {
  const reservation = {
    'id': 'reservation-1',
    'event_id': 'event-1',
    'status': 'confirmed',
    'quantity': 1,
    'events': {'title': 'Conference'},
  };

  test('attendee dates, nullable contact fields and reservation relation round trip', () {
    final attendee = ReservationAttendee.fromJson({
      'id': 'attendee-1',
      'reservation_id': 'reservation-1',
      'full_name': 'Asha Patel',
      'email': null,
      'phone': null,
      'checked_in_at': null,
      'created_at': '2026-10-01T10:00:00.000Z',
      'updated_at': '2026-10-01T10:00:00.000Z',
      'event_reservations': reservation,
    });

    expect(attendee.email, isNull);
    expect(attendee.checkedInAt, isNull);
    expect(attendee.reservation?['status'], 'confirmed');
    expect(
      ReservationAttendee.fromJson(attendee.toJson()).toJson(),
      attendee.toJson(),
    );
  });

  test('attendee parses a check-in timestamp', () {
    final attendee = ReservationAttendee.fromJson({
      'id': 'attendee-1',
      'reservation_id': 'reservation-1',
      'full_name': 'Asha Patel',
      'created_at': '2026-10-01T10:00:00.000Z',
      'updated_at': '2026-10-01T10:00:00.000Z',
      'checked_in_at': '2026-10-02T11:30:00.000Z',
    });

    expect(attendee.checkedInAt, DateTime.utc(2026, 10, 2, 11, 30));
  });
}

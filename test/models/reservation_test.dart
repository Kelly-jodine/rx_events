import 'package:flutter_test/flutter_test.dart';
import 'package:rx_events/models/reservation.dart';

void main() {
  final fixture = <String, Object?>{
    'id': 'reservation-1',
    'event_id': 'event-1',
    'created_by': 'user-1',
    'contact_name': 'Asha Patel',
    'contact_email': 'asha@example.invalid',
    'contact_phone': null,
    'quantity': 2,
    'status': 'pending',
    'created_at': '2026-10-01T10:00:00.000Z',
    'updated_at': '2026-10-01T10:00:00.000Z',
    'events': {
      'title': 'Conference',
      'starts_at': '2026-11-01T10:00:00.000Z',
    },
  };

  test('reservation maps database values and round trips its columns', () {
    final reservation = Reservation.fromJson(fixture);
    expect(reservation.id, 'reservation-1');
    expect(reservation.createdBy, 'user-1');
    expect(reservation.eventTitle, 'Conference');
    expect(reservation.eventStartsAt, DateTime.utc(2026, 11, 1, 10));
    expect(reservation.contactPhone, isNull);
    expect(Reservation.fromJson(reservation.toJson()).toJson(), reservation.toJson());
  });

  test('reservation statuses match the database constraint values', () {
    for (final status in ReservationStatus.values) {
      expect(ReservationStatus.fromDatabaseValue(status.databaseValue), status);
    }
    expect(() => ReservationStatus.fromDatabaseValue('paid'), throwsFormatException);
  });

  test('reservation rejects malformed quantity and dates', () {
    expect(
      () => Reservation.fromJson({...fixture, 'quantity': 'two'}),
      throwsA(isA<TypeError>()),
    );
    expect(
      () => Reservation.fromJson({...fixture, 'created_at': 'invalid'}),
      throwsFormatException,
    );
  });
}

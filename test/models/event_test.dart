import 'package:flutter_test/flutter_test.dart';
import 'package:rx_events/models/event.dart';

void main() {
  Event makeEvent({
    DateTime? startsAt,
    DateTime? endsAt,
    int? capacity = 250,
    String title = 'Conference',
    String timezone = 'Asia/Kolkata',
  }) {
    return Event(
      id: 'event-1',
      organizationId: 'org-1',
      createdBy: 'user-1',
      title: title,
      description: 'An event description',
      startsAt: startsAt ?? DateTime.utc(2026, 5, 1, 10),
      endsAt: endsAt ?? DateTime.utc(2026, 5, 1, 12),
      timezone: timezone,
      location: 'Rajkot',
      capacity: capacity,
      status: EventStatus.published,
      imagePath: 'events/event-1/cover.png',
      createdAt: DateTime.utc(2026, 4, 1),
      updatedAt: DateTime.utc(2026, 4, 2),
    );
  }

  test('event serializes to and from database JSON', () {
    final event = makeEvent();

    expect(Event.fromJson(event.toJson()).toJson(), event.toJson());
  });

  test('event supports nullable fields and capacity', () {
    final event = Event.fromJson({
      ...makeEvent(capacity: null).toJson(),
      'description': null,
      'location': null,
      'capacity': null,
      'image_path': null,
    });

    expect(event.description, isNull);
    expect(event.location, isNull);
    expect(event.capacity, isNull);
    expect(event.imagePath, isNull);
  });

  test('event rejects an end time that is not after the start time', () {
    expect(
      () => makeEvent(
        startsAt: DateTime.utc(2026, 5, 1, 12),
        endsAt: DateTime.utc(2026, 5, 1, 12),
      ),
      throwsArgumentError,
    );
  });

  test('event rejects a non-positive capacity', () {
    expect(
      () => makeEvent(capacity: 0),
      throwsArgumentError,
    );
  });

  test('event rejects whitespace-only titles and timezones', () {
    for (final whitespace in ['   ', '\t', '\u00A0', '\uFEFF']) {
      expect(
        () => makeEvent(title: whitespace),
        throwsArgumentError,
      );
      expect(
        () => makeEvent(timezone: whitespace),
        throwsArgumentError,
      );
    }
  });

  test('event rejects unknown database statuses', () {
    expect(
      () => EventStatus.fromDatabaseValue('upcoming'),
      throwsFormatException,
    );
  });
}

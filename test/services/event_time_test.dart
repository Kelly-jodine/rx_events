import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rx_events/services/event_time.dart';
import 'package:timezone/data/latest.dart' as timezone_data;

void main() {
  setUpAll(timezone_data.initializeTimeZones);

  test('converts event wall time using the selected IANA timezone', () {
    final value = EventTime.toUtc(
      date: DateTime(2026, 11, 1),
      time: const TimeOfDay(hour: 9, minute: 30),
      timezone: 'Asia/Kolkata',
    );

    expect(value, DateTime.utc(2026, 11, 1, 4));
  });

  test('rejects local times skipped by a daylight-saving transition', () {
    expect(
      () => EventTime.toUtc(
        date: DateTime(2026, 3, 8),
        time: const TimeOfDay(hour: 2, minute: 30),
        timezone: 'America/New_York',
      ),
      throwsArgumentError,
    );
  });
}

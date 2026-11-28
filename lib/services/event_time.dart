import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

class EventTime {
  EventTime._();

  static DateTime toUtc({
    required DateTime date,
    required TimeOfDay time,
    required String timezone,
  }) {
    final location = tz.getLocation(timezone.trim());
    final local = tz.TZDateTime(
      location,
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (local.year != date.year ||
        local.month != date.month ||
        local.day != date.day ||
        local.hour != time.hour ||
        local.minute != time.minute) {
      throw ArgumentError('The selected local time does not exist in this timezone.');
    }
    return local.toUtc();
  }

  static tz.TZDateTime inZone(DateTime value, String timezone) =>
      tz.TZDateTime.from(value.toUtc(), tz.getLocation(timezone));
}

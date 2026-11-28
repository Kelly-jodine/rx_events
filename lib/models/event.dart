enum EventStatus {
  draft('draft'),
  published('published'),
  cancelled('cancelled');

  const EventStatus(this.databaseValue);

  final String databaseValue;

  static EventStatus fromDatabaseValue(Object? value) {
    if (value is String) {
      for (final status in values) {
        if (status.databaseValue == value) {
          return status;
        }
      }
    }
    throw FormatException('Unknown event status: $value.');
  }
}

class Event {
  Event({
    required this.id,
    required this.organizationId,
    required this.createdBy,
    required this.title,
    this.description,
    required this.startsAt,
    required this.endsAt,
    required this.timezone,
    this.location,
    this.capacity,
    required this.status,
    this.imagePath,
    required this.createdAt,
    required this.updatedAt,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Must not be empty.');
    }
    if (organizationId.trim().isEmpty) {
      throw ArgumentError.value(
        organizationId,
        'organizationId',
        'Must not be empty.',
      );
    }
    if (createdBy.trim().isEmpty) {
      throw ArgumentError.value(createdBy, 'createdBy', 'Must not be empty.');
    }
    if (title.trim().isEmpty || title.trim().runes.length > 160) {
      throw ArgumentError.value(
        title,
        'title',
        'Must contain between 1 and 160 characters.',
      );
    }
    if (!endsAt.isAfter(startsAt)) {
      throw ArgumentError.value(
        endsAt,
        'endsAt',
        'Must be later than startsAt.',
      );
    }
    if (timezone.trim().isEmpty) {
      throw ArgumentError.value(timezone, 'timezone', 'Must not be empty.');
    }
    final eventCapacity = capacity;
    if (eventCapacity != null && eventCapacity <= 0) {
      throw ArgumentError.value(capacity, 'capacity', 'Must be positive.');
    }
  }

  final String id;
  final String organizationId;
  final String createdBy;
  final String title;
  final String? description;
  final DateTime startsAt;
  final DateTime endsAt;
  final String timezone;
  final String? location;
  final int? capacity;
  final EventStatus status;
  final String? imagePath;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Event.fromJson(Map<String, Object?> json) {
    return Event(
      id: _requiredString(json['id'], 'id'),
      organizationId: _requiredString(
        json['organization_id'],
        'organization_id',
      ),
      createdBy: _requiredString(json['created_by'], 'created_by'),
      title: _requiredString(json['title'], 'title'),
      description: _optionalString(json['description'], 'description'),
      startsAt: _requiredDateTime(json['starts_at'], 'starts_at'),
      endsAt: _requiredDateTime(json['ends_at'], 'ends_at'),
      timezone: _requiredString(json['timezone'], 'timezone'),
      location: _optionalString(json['location'], 'location'),
      capacity: _optionalInt(json['capacity'], 'capacity'),
      status: EventStatus.fromDatabaseValue(json['status']),
      imagePath: _optionalString(json['image_path'], 'image_path'),
      createdAt: _requiredDateTime(json['created_at'], 'created_at'),
      updatedAt: _requiredDateTime(json['updated_at'], 'updated_at'),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'organization_id': organizationId,
    'created_by': createdBy,
    'title': title,
    'description': description,
    'starts_at': startsAt.toUtc().toIso8601String(),
    'ends_at': endsAt.toUtc().toIso8601String(),
    'timezone': timezone,
    'location': location,
    'capacity': capacity,
    'status': status.databaseValue,
    'image_path': imagePath,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };
}

String _requiredString(Object? value, String field) {
  if (value is String && value.trim().isNotEmpty) {
    return value;
  }
  throw FormatException('Expected a non-empty string for $field.');
}

String? _optionalString(Object? value, String field) {
  if (value == null) {
    return null;
  }
  if (value is String) {
    return value;
  }
  throw FormatException('Expected a string or null for $field.');
}

int? _optionalInt(Object? value, String field) {
  if (value == null) {
    return null;
  }
  if (value is int) {
    return value;
  }
  throw FormatException('Expected an integer or null for $field.');
}

DateTime _requiredDateTime(Object? value, String field) {
  final text = _requiredString(value, field);
  try {
    return DateTime.parse(text);
  } on FormatException {
    throw FormatException('Expected an ISO 8601 date for $field.');
  }
}

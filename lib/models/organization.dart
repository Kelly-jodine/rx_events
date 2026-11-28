class Organization {
  Organization({
    required this.id,
    required this.name,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Must not be empty.');
    }
    if (name.trim().isEmpty || name.trim().runes.length > 120) {
      throw ArgumentError.value(
        name,
        'name',
        'Must contain between 1 and 120 characters.',
      );
    }
    if (createdBy.trim().isEmpty) {
      throw ArgumentError.value(createdBy, 'createdBy', 'Must not be empty.');
    }
  }

  final String id;
  final String name;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Organization.fromJson(Map<String, Object?> json) {
    return Organization(
      id: _requiredString(json['id'], 'id'),
      name: _requiredString(json['name'], 'name'),
      createdBy: _requiredString(json['created_by'], 'created_by'),
      createdAt: _requiredDateTime(json['created_at'], 'created_at'),
      updatedAt: _requiredDateTime(json['updated_at'], 'updated_at'),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'created_by': createdBy,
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

DateTime _requiredDateTime(Object? value, String field) {
  final text = _requiredString(value, field);
  try {
    return DateTime.parse(text);
  } on FormatException {
    throw FormatException('Expected an ISO 8601 date for $field.');
  }
}

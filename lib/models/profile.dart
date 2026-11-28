class Profile {
  Profile({
    required this.id,
    this.displayName,
    this.phone,
    this.avatarPath,
    required this.createdAt,
    required this.updatedAt,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Must not be empty.');
    }
  }

  final String id;
  final String? displayName;
  final String? phone;
  final String? avatarPath;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Profile.fromJson(Map<String, Object?> json) {
    return Profile(
      id: _requiredString(json['id'], 'id'),
      displayName: _optionalString(json['display_name'], 'display_name'),
      phone: _optionalString(json['phone'], 'phone'),
      avatarPath: _optionalString(json['avatar_path'], 'avatar_path'),
      createdAt: _requiredDateTime(json['created_at'], 'created_at'),
      updatedAt: _requiredDateTime(json['updated_at'], 'updated_at'),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'display_name': displayName,
    'phone': phone,
    'avatar_path': avatarPath,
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

DateTime _requiredDateTime(Object? value, String field) {
  final text = _requiredString(value, field);
  try {
    return DateTime.parse(text);
  } on FormatException {
    throw FormatException('Expected an ISO 8601 date for $field.');
  }
}

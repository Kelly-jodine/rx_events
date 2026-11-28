enum OrganizationMemberRole {
  owner('owner'),
  member('member');

  const OrganizationMemberRole(this.databaseValue);

  final String databaseValue;

  static OrganizationMemberRole fromDatabaseValue(Object? value) {
    if (value is String) {
      for (final role in values) {
        if (role.databaseValue == value) {
          return role;
        }
      }
    }
    throw FormatException('Unknown organization member role: $value.');
  }
}

class OrganizationMember {
  OrganizationMember({
    required this.organizationId,
    required this.userId,
    required this.role,
    required this.createdAt,
  }) {
    if (organizationId.trim().isEmpty) {
      throw ArgumentError.value(
        organizationId,
        'organizationId',
        'Must not be empty.',
      );
    }
    if (userId.trim().isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'Must not be empty.');
    }
  }

  final String organizationId;
  final String userId;
  final OrganizationMemberRole role;
  final DateTime createdAt;

  factory OrganizationMember.fromJson(Map<String, Object?> json) {
    return OrganizationMember(
      organizationId: _requiredString(
        json['organization_id'],
        'organization_id',
      ),
      userId: _requiredString(json['user_id'], 'user_id'),
      role: OrganizationMemberRole.fromDatabaseValue(json['role']),
      createdAt: _requiredDateTime(json['created_at'], 'created_at'),
    );
  }

  Map<String, Object?> toJson() => {
    'organization_id': organizationId,
    'user_id': userId,
    'role': role.databaseValue,
    'created_at': createdAt.toUtc().toIso8601String(),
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

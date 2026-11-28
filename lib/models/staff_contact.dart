class StaffContact {
  const StaffContact({
    required this.id,
    required this.organizationId,
    required this.fullName,
    this.email,
    this.phone,
    this.position,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.createdBy,
  });

  final String id;
  final String organizationId;
  final String fullName;
  final String? email;
  final String? phone;
  final String? position;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? createdBy;

  factory StaffContact.fromJson(Map<String, Object?> json) => StaffContact(
    id: json['id'] as String,
    organizationId: json['organization_id'] as String,
    fullName: json['full_name'] as String,
    email: json['email'] as String?,
    phone: json['phone'] as String?,
    position: json['position'] as String?,
    isActive: json['is_active'] as bool,
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
    createdBy: json['created_by'] as String?,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'organization_id': organizationId,
    'full_name': fullName,
    'email': email,
    'phone': phone,
    'position': position,
    'is_active': isActive,
    'created_by': createdBy,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };
}

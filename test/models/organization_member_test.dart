import 'package:flutter_test/flutter_test.dart';
import 'package:rx_events/models/organization_member.dart';

void main() {
  test('organization member serializes role and fields', () {
    final member = OrganizationMember(
      organizationId: 'org-1',
      userId: 'user-1',
      role: OrganizationMemberRole.owner,
      createdAt: DateTime.utc(2026, 3, 4, 5, 6),
    );

    expect(
      OrganizationMember.fromJson(member.toJson()).toJson(),
      member.toJson(),
    );
    expect(member.toJson()['role'], 'owner');
  });

  test('organization member parses the member role', () {
    final member = OrganizationMember.fromJson({
      'organization_id': 'org-1',
      'user_id': 'user-2',
      'role': 'member',
      'created_at': '2026-03-04T05:06:00.000Z',
    });

    expect(member.role, OrganizationMemberRole.member);
  });

  test('organization member rejects unknown roles', () {
    expect(
      () => OrganizationMemberRole.fromDatabaseValue('admin'),
      throwsFormatException,
    );
  });
}

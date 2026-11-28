import 'package:flutter_test/flutter_test.dart';
import 'package:rx_events/models/staff_contact.dart';

void main() {
  test('staff contact preserves database fields and nullable details', () {
    final contact = StaffContact.fromJson({
      'id': 'contact-1',
      'organization_id': 'org-1',
      'full_name': 'Mina Rao',
      'email': null,
      'phone': null,
      'position': null,
      'is_active': true,
      'created_by': 'owner-1',
      'created_at': '2026-10-01T10:00:00.000Z',
      'updated_at': '2026-10-01T10:00:00.000Z',
    });

    expect(contact.createdBy, 'owner-1');
    expect(contact.email, isNull);
    expect(contact.isActive, isTrue);
    expect(StaffContact.fromJson(contact.toJson()).toJson(), contact.toJson());
  });
}

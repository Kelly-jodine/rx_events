import 'package:flutter_test/flutter_test.dart';
import 'package:rx_events/models/organization.dart';

void main() {
  test('organization serializes to and from database JSON', () {
    final organization = Organization(
      id: 'org-1',
      name: 'Rx Events',
      createdBy: 'user-1',
      createdAt: DateTime.utc(2026, 2, 3, 4, 5),
      updatedAt: DateTime.utc(2026, 2, 4, 5, 6),
    );

    expect(
      Organization.fromJson(organization.toJson()).toJson(),
      organization.toJson(),
    );
  });

  test('organization rejects a blank name', () {
    for (final blankName in ['  ', '\t', '\u00A0', '\uFEFF']) {
      expect(
        () => Organization(
          id: 'org-1',
          name: blankName,
          createdBy: 'user-1',
          createdAt: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
        ),
        throwsArgumentError,
      );
    }
  });

  test('organization rejects an overlong name from JSON', () {
    expect(
      () => Organization.fromJson({
        'id': 'org-1',
        'name': List.filled(121, 'a').join(),
        'created_by': 'user-1',
        'created_at': '2026-02-03T04:05:00.000Z',
        'updated_at': '2026-02-04T05:06:00.000Z',
      }),
      throwsArgumentError,
    );
  });
}

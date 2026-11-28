import 'package:flutter_test/flutter_test.dart';
import 'package:rx_events/models/profile.dart';

void main() {
  test('profile serializes to and from database JSON', () {
    final profile = Profile(
      id: 'user-1',
      displayName: 'Asha',
      phone: '+911234567890',
      avatarPath: 'profiles/user-1/avatar.png',
      createdAt: DateTime.utc(2026, 1, 2, 3, 4),
      updatedAt: DateTime.utc(2026, 1, 3, 4, 5),
    );

    expect(Profile.fromJson(profile.toJson()).toJson(), profile.toJson());
  });

  test('profile accepts nullable fields', () {
    final profile = Profile.fromJson({
      'id': 'user-1',
      'display_name': null,
      'phone': null,
      'avatar_path': null,
      'created_at': '2026-01-02T03:04:00.000Z',
      'updated_at': '2026-01-03T04:05:00.000Z',
    });

    expect(profile.displayName, isNull);
    expect(profile.phone, isNull);
    expect(profile.avatarPath, isNull);
  });

  test('profile rejects malformed dates', () {
    expect(
      () => Profile.fromJson({
        'id': 'user-1',
        'created_at': 'not-a-date',
        'updated_at': '2026-01-03T04:05:00.000Z',
      }),
      throwsFormatException,
    );
  });

  test('profile rejects an empty user id', () {
    expect(
      () => Profile(
        id: ' ',
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ),
      throwsArgumentError,
    );
  });
}

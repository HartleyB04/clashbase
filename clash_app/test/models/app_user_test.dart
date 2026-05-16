import 'package:clash_app/models/app_user.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final testTimestamp = Timestamp.fromDate(DateTime(2024, 1, 1));

  final testJson = {
    'uid': 'uid-123',
    'username': 'clashking',
    'displayName': 'Clash King',
    'avatarUrl': 'https://example.com/avatar.jpg',
    'bio': 'I love Clash of Clans',
    'createdAt': testTimestamp,
  };

  group('AppUser.fromJson', () {
    test('parses all fields correctly', () {
      final user = AppUser.fromJson(testJson);

      expect(user.uid, 'uid-123');
      expect(user.username, 'clashking');
      expect(user.displayName, 'Clash King');
      expect(user.avatarUrl, 'https://example.com/avatar.jpg');
      expect(user.bio, 'I love Clash of Clans');
    });

    test('handles missing optional fields', () {
      final minimalJson = {
        'uid': 'uid-123',
        'username': 'clashking',
        'displayName': 'Clash King',
        'createdAt': testTimestamp,
      };

      final user = AppUser.fromJson(minimalJson);
      expect(user.avatarUrl, null);
      expect(user.bio, null);
    });

    test('ignores legacy totalUpvotes and baseCount fields if present', () {
      final json = {
        'uid': 'uid-123',
        'username': 'clashking',
        'displayName': 'Clash King',
        'totalUpvotes': 42,
        'baseCount': 7,
        'createdAt': testTimestamp,
      };

      // Should parse without throwing even if Firestore doc still has old fields.
      final user = AppUser.fromJson(json);
      expect(user.uid, 'uid-123');
    });
  });

  group('AppUser.toJson', () {
    test('serialises all fields correctly', () {
      final user = AppUser(
        uid: 'uid-123',
        username: 'clashking',
        displayName: 'Clash King',
        createdAt: DateTime(2024, 1, 1),
      );

      final json = user.toJson();
      expect(json['uid'], 'uid-123');
      expect(json['username'], 'clashking');
      expect(json.containsKey('totalUpvotes'), false);
      expect(json.containsKey('baseCount'), false);
    });

    test('round-trips correctly through fromJson and toJson', () {
      final user = AppUser.fromJson(testJson);
      final json = user.toJson();
      final user2 = AppUser.fromJson(json);

      expect(user2.uid, user.uid);
      expect(user2.username, user.username);
      expect(user2.displayName, user.displayName);
    });
  });

  group('AppUser.copyWith', () {
    test('updates only specified fields', () {
      final user = AppUser.fromJson(testJson);
      final updated = user.copyWith(username: 'newname', bio: 'Updated bio');

      expect(updated.username, 'newname');
      expect(updated.bio, 'Updated bio');
      expect(updated.uid, user.uid);
      expect(updated.displayName, user.displayName);
    });

    test('preserves unchanged fields', () {
      final user = AppUser.fromJson(testJson);
      final updated = user.copyWith(username: 'newname');

      expect(updated.avatarUrl, user.avatarUrl);
      expect(updated.createdAt, user.createdAt);
    });
  });
}

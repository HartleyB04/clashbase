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
    'totalUpvotes': 42,
    'baseCount': 7,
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
      expect(user.totalUpvotes, 42);
      expect(user.baseCount, 7);
    });

    test('handles missing optional fields', () {
      final minimalJson = {
        'uid': 'uid-123',
        'username': 'clashking',
        'displayName': 'Clash King',
        'totalUpvotes': 0,
        'baseCount': 0,
        'createdAt': testTimestamp,
      };

      final user = AppUser.fromJson(minimalJson);
      expect(user.avatarUrl, null);
      expect(user.bio, null);
    });

    test('defaults totalUpvotes and baseCount to 0 if missing', () {
      final json = {
        'uid': 'uid-123',
        'username': 'clashking',
        'displayName': 'Clash King',
        'createdAt': testTimestamp,
      };

      final user = AppUser.fromJson(json);
      expect(user.totalUpvotes, 0);
      expect(user.baseCount, 0);
    });
  });

  group('AppUser.toJson', () {
    test('serialises all fields correctly', () {
      final user = AppUser(
        uid: 'uid-123',
        username: 'clashking',
        displayName: 'Clash King',
        totalUpvotes: 42,
        baseCount: 7,
        createdAt: DateTime(2024, 1, 1),
      );

      final json = user.toJson();
      expect(json['uid'], 'uid-123');
      expect(json['username'], 'clashking');
      expect(json['totalUpvotes'], 42);
      expect(json['baseCount'], 7);
    });

    test('round-trips correctly through fromJson and toJson', () {
      final user = AppUser.fromJson(testJson);
      final json = user.toJson();
      final user2 = AppUser.fromJson(json);

      expect(user2.uid, user.uid);
      expect(user2.username, user.username);
      expect(user2.totalUpvotes, user.totalUpvotes);
    });
  });

  group('AppUser.copyWith', () {
    test('updates only specified fields', () {
      final user = AppUser.fromJson(testJson);
      final updated = user.copyWith(username: 'newname', totalUpvotes: 100);

      expect(updated.username, 'newname');
      expect(updated.totalUpvotes, 100);
      expect(updated.uid, user.uid);
      expect(updated.displayName, user.displayName);
    });
  });
}
import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final testTimestamp = Timestamp.fromDate(DateTime(2024, 1, 1));

  final testJson = {
    'baseId': 'base-123',
    'authorId': 'author-123',
    'authorName': 'ClashKing',
    'title': 'Anti 3-star War Base',
    'description': 'Great base for war',
    'clanCastle': 'Dragon, Balloons x5',
    'townHallLevel': 15,
    'villageType': 'home',
    'baseType': 'war',
    'imageUrl': 'https://example.com/image.jpg',
    'copyLink':
        'https://link.clashofclans.com/en/?action=OpenLayout&id=TH15%3AWB%3Atest',
    'upvoteCount': 42,
    'saveCount': 10,
    'tags': ['anti-3star', 'electro-drag'],
    'createdAt': testTimestamp,
    'updatedAt': testTimestamp,
  };

  group('Base.fromJson', () {
    test('parses all fields correctly', () {
      final base = Base.fromJson(testJson);

      expect(base.baseId, 'base-123');
      expect(base.authorId, 'author-123');
      expect(base.authorName, 'ClashKing');
      expect(base.title, 'Anti 3-star War Base');
      expect(base.description, 'Great base for war');
      expect(base.clanCastle, 'Dragon, Balloons x5');
      expect(base.townHallLevel, 15);
      expect(base.villageType, VillageType.home);
      expect(base.baseType, BaseType.war);
      expect(base.upvoteCount, 42);
      expect(base.saveCount, 10);
      expect(base.tags, ['anti-3star', 'electro-drag']);
    });

    test('handles missing optional fields', () {
      final minimalJson = Map<String, dynamic>.from(testJson)
        ..remove('description')
        ..remove('clanCastle');

      final base = Base.fromJson(minimalJson);
      expect(base.description, null);
      expect(base.clanCastle, null);
    });

    test('defaults upvoteCount and saveCount to 0 if missing', () {
      final json = Map<String, dynamic>.from(testJson)
        ..remove('upvoteCount')
        ..remove('saveCount');

      final base = Base.fromJson(json);
      expect(base.upvoteCount, 0);
      expect(base.saveCount, 0);
    });

    test('defaults authorName to Unknown if missing', () {
      final json = Map<String, dynamic>.from(testJson)
        ..remove('authorName');

      final base = Base.fromJson(json);
      expect(base.authorName, 'Unknown');
    });

    test('parses builder village type correctly', () {
      final json = Map<String, dynamic>.from(testJson)
        ..['villageType'] = 'builder';

      final base = Base.fromJson(json);
      expect(base.villageType, VillageType.builder);
    });

    test('parses all base types correctly', () {
      for (final type in BaseType.values) {
        final json = Map<String, dynamic>.from(testJson)
          ..['baseType'] = type.name;
        expect(Base.fromJson(json).baseType, type);
      }
    });
  });

  group('Base.toJson', () {
    test('serialises all fields correctly', () {
      final base = Base.fromJson(testJson);
      final json = base.toJson();

      expect(json['baseId'], 'base-123');
      expect(json['townHallLevel'], 15);
      expect(json['villageType'], 'home');
      expect(json['baseType'], 'war');
      expect(json['upvoteCount'], 42);
      expect(json['tags'], ['anti-3star', 'electro-drag']);
    });

    test('round-trips correctly through fromJson and toJson', () {
      final base = Base.fromJson(testJson);
      final json = base.toJson();
      final base2 = Base.fromJson(json);

      expect(base2.baseId, base.baseId);
      expect(base2.title, base.title);
      expect(base2.villageType, base.villageType);
      expect(base2.baseType, base.baseType);
      expect(base2.upvoteCount, base.upvoteCount);
      expect(base2.tags, base.tags);
    });
  });

  group('Base.copyWith', () {
    test('updates only specified fields', () {
      final base = Base.fromJson(testJson);
      final updated = base.copyWith(
        title: 'New Title',
        upvoteCount: 99,
        villageType: VillageType.builder,
      );

      expect(updated.title, 'New Title');
      expect(updated.upvoteCount, 99);
      expect(updated.villageType, VillageType.builder);
      expect(updated.baseId, base.baseId);
      expect(updated.authorId, base.authorId);
      expect(updated.baseType, base.baseType);
    });

    test('preserves createdAt when not specified', () {
      final base = Base.fromJson(testJson);
      final updated = base.copyWith(title: 'New Title');
      expect(updated.createdAt, base.createdAt);
    });
  });
}
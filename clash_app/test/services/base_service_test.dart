import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/services/base_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late BaseService baseService;

  Base makeBase({
    String id = 'base-1',
    String authorId = 'author-1',
    int townHallLevel = 15,
  }) {
    final now = DateTime(2024, 1, 1);
    return Base(
      baseId: id,
      authorId: authorId,
      authorName: 'TestUser',
      title: 'Test Base',
      townHallLevel: townHallLevel,
      villageType: VillageType.home,
      baseType: BaseType.war,
      imageUrl: 'https://example.com/image.jpg',
      copyLink:
          'https://link.clashofclans.com/en/?action=OpenLayout&id=TH15%3AWB%3Atest',
      upvoteCount: 0,
      saveCount: 0,
      tags: [],
      createdAt: now,
      updatedAt: now,
    );
  }

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    baseService = BaseService(firestore: fakeFirestore);
  });

  group('BaseService.createBase', () {
    test('writes base document to Firestore', () async {
      final base = makeBase();
      await baseService.createBase(base);

      final doc =
          await fakeFirestore.collection('bases').doc('base-1').get();
      expect(doc.exists, true);
      expect(doc.data()!['title'], 'Test Base');
      expect(doc.data()!['authorId'], 'author-1');
    });

    test('stores correct townHallLevel', () async {
      final base = makeBase(townHallLevel: 12);
      await baseService.createBase(base);

      final doc =
          await fakeFirestore.collection('bases').doc('base-1').get();
      expect(doc.data()!['townHallLevel'], 12);
    });
  });

  group('BaseService.getBase', () {
    test('returns correct base for existing id', () async {
      final base = makeBase();
      await baseService.createBase(base);

      final fetched = await baseService.getBase('base-1');
      expect(fetched.baseId, 'base-1');
      expect(fetched.title, 'Test Base');
      expect(fetched.townHallLevel, 15);
    });

    test('throws when base does not exist', () async {
      expect(
        () => baseService.getBase('nonexistent-id'),
        throwsException,
      );
    });
  });

  group('BaseService.updateBase', () {
    test('updates specified fields only', () async {
      final base = makeBase();
      await baseService.createBase(base);

      await baseService.updateBase('base-1', {'title': 'Updated Title'});

      final doc =
          await fakeFirestore.collection('bases').doc('base-1').get();
      expect(doc.data()!['title'], 'Updated Title');
      // Other fields unchanged.
      expect(doc.data()!['authorId'], 'author-1');
    });
  });

  group('BaseService.deleteBase', () {
    test('removes base document from Firestore', () async {
      final base = makeBase();
      await baseService.createBase(base);

      await baseService.deleteBase('base-1');

      final doc =
          await fakeFirestore.collection('bases').doc('base-1').get();
      expect(doc.exists, false);
    });
  });

  group('BaseService.basesStream', () {
    test('emits list of bases', () async {
      await baseService.createBase(makeBase(id: 'base-1'));
      await baseService.createBase(makeBase(id: 'base-2'));

      final bases = await baseService.basesStream().first;
      expect(bases.length, 2);
    });

    test('emits empty list when no bases exist', () async {
      final bases = await baseService.basesStream().first;
      expect(bases, isEmpty);
    });
  });

  group('BaseService.toggleUpvote', () {
    setUp(() async {
      await baseService.createBase(makeBase());
    });

    test('creates upvote document and increments count', () async {
      await baseService.toggleUpvote('base-1', 'user-1', false);

      final upvoteDoc = await fakeFirestore
          .collection('upvotes')
          .doc('user-1_base-1')
          .get();
      expect(upvoteDoc.exists, true);

      final baseDoc =
          await fakeFirestore.collection('bases').doc('base-1').get();
      expect(baseDoc.data()!['upvoteCount'], 1);
    });

    test('removes upvote document and decrements count', () async {
      // First upvote.
      await baseService.toggleUpvote('base-1', 'user-1', false);
      // Then remove.
      await baseService.toggleUpvote('base-1', 'user-1', true);

      final upvoteDoc = await fakeFirestore
          .collection('upvotes')
          .doc('user-1_base-1')
          .get();
      expect(upvoteDoc.exists, false);

      final baseDoc =
          await fakeFirestore.collection('bases').doc('base-1').get();
      expect(baseDoc.data()!['upvoteCount'], -1);
    });
  });

  group('BaseService.toggleSave', () {
    setUp(() async {
      await baseService.createBase(makeBase());
    });

    test('creates save document and increments saveCount', () async {
      await baseService.toggleSave('base-1', 'user-1', false);

      final saveDoc = await fakeFirestore
          .collection('savedBases')
          .doc('user-1_base-1')
          .get();
      expect(saveDoc.exists, true);

      final baseDoc =
          await fakeFirestore.collection('bases').doc('base-1').get();
      expect(baseDoc.data()!['saveCount'], 1);
    });

    test('removes save document when already saved', () async {
      await baseService.toggleSave('base-1', 'user-1', false);
      await baseService.toggleSave('base-1', 'user-1', true);

      final saveDoc = await fakeFirestore
          .collection('savedBases')
          .doc('user-1_base-1')
          .get();
      expect(saveDoc.exists, false);
    });
  });

  group('BaseService.getUpvotedBaseIds', () {
    test('returns set of base ids upvoted by user', () async {
      await fakeFirestore.collection('upvotes').doc('user-1_base-1').set({
        'userId': 'user-1',
        'baseId': 'base-1',
      });
      await fakeFirestore.collection('upvotes').doc('user-1_base-2').set({
        'userId': 'user-1',
        'baseId': 'base-2',
      });

      final ids = await baseService.getUpvotedBaseIds('user-1');
      expect(ids, {'base-1', 'base-2'});
    });

    test('returns empty set when user has no upvotes', () async {
      final ids = await baseService.getUpvotedBaseIds('user-with-no-upvotes');
      expect(ids, isEmpty);
    });
  });

  group('BaseService.getSavedBaseIds', () {
    test('returns set of base ids saved by user', () async {
      await fakeFirestore.collection('savedBases').doc('user-1_base-1').set({
        'userId': 'user-1',
        'baseId': 'base-1',
      });

      final ids = await baseService.getSavedBaseIds('user-1');
      expect(ids, {'base-1'});
    });

    test('returns empty set when user has no saved bases', () async {
      final ids = await baseService.getSavedBaseIds('user-with-nothing-saved');
      expect(ids, isEmpty);
    });
  });
}
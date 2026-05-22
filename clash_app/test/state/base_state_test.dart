import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/services/base_service.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'base_state_test.mocks.dart';

@GenerateMocks([BaseService])
void main() {
  late MockBaseService mockBaseService;
  late BaseState baseState;

  // Helper to create a test base with sensible defaults.
  Base makeBase({
    String id = 'base-1',
    int townHallLevel = 15,
    BaseType baseType = BaseType.war,
    VillageType villageType = VillageType.home,
    int upvoteCount = 0,
    int saveCount = 0,
    DateTime? createdAt,
  }) {
    return Base(
      baseId: id,
      authorId: 'author-1',
      authorName: 'TestUser',
      title: 'Test Base $id',
      townHallLevel: townHallLevel,
      villageType: villageType,
      baseType: baseType,
      imageUrl: 'https://example.com/image.jpg',
      copyLink:
          'https://link.clashofclans.com/en/?action=OpenLayout&id=TH$townHallLevel%3AWB%3Atest',
      upvoteCount: upvoteCount,
      saveCount: saveCount,
      tags: [],
      createdAt: createdAt ?? DateTime(2024, 1, 1),
      updatedAt: DateTime(2024, 1, 1),
    );
  }

  setUp(() {
    mockBaseService = MockBaseService();
    when(mockBaseService.basesStream()).thenAnswer((_) => const Stream.empty());
    baseState = BaseState(baseService: mockBaseService);
  });

  group('BaseState initial state', () {
    test('starts with empty bases and no filters', () {
      expect(baseState.bases, isEmpty);
      expect(baseState.isLoading, false);
      expect(baseState.errorMessage, null);
      expect(baseState.selectedTownHall, null);
      expect(baseState.selectedTypes, isEmpty);
      expect(baseState.selectedVillage, VillageType.home);
      expect(baseState.sortBy, SortOption.newest);
    });
  });

  group('BaseState filtering', () {
    setUp(() {
      // Directly populate _allBases via startListening stream.
      when(mockBaseService.basesStream()).thenAnswer(
        (_) => Stream.value([
          makeBase(id: '1', townHallLevel: 15, baseType: BaseType.war,
              villageType: VillageType.home, upvoteCount: 10,
              createdAt: DateTime(2024, 1, 3)),
          makeBase(id: '2', townHallLevel: 12, baseType: BaseType.farming,
              villageType: VillageType.home, upvoteCount: 50,
              createdAt: DateTime(2024, 1, 2)),
          makeBase(id: '3', townHallLevel: 8, baseType: BaseType.war,
              villageType: VillageType.builder, upvoteCount: 5,
              createdAt: DateTime(2024, 1, 1)),
          makeBase(id: '4', townHallLevel: 15, baseType: BaseType.cwl,
              villageType: VillageType.home, upvoteCount: 30,
              saveCount: 20, createdAt: DateTime(2024, 1, 4)),
        ]),
      );
      baseState = BaseState(baseService: mockBaseService);
      baseState.startListening();
    });

    test('default state shows only home village bases', () {
      // Village filter defaults to home — builder base (id 3) is excluded.
      expect(baseState.bases.length, 3);
      expect(baseState.bases.every((b) => b.villageType == VillageType.home), true);
    });

    test('TH level filter returns only matching bases', () {
      baseState.setTownHallFilter(15);
      expect(baseState.bases.length, 2);
      expect(baseState.bases.every((b) => b.townHallLevel == 15), true);
    });

    test('TH level filter with no matches returns empty list', () {
      baseState.setTownHallFilter(1);
      expect(baseState.bases, isEmpty);
    });

    test('base type filter returns only matching bases', () {
      // Village filter is home by default; only 1 war base is home village (id 1).
      // id 3 is war but builder base — excluded by the village filter.
      baseState.toggleTypeFilter(BaseType.war);
      expect(baseState.bases.length, 1);
      expect(baseState.bases.every((b) => b.baseType == BaseType.war), true);
    });

    test('multi-select type filter returns bases matching any selected type', () {
      baseState.toggleTypeFilter(BaseType.war);
      baseState.toggleTypeFilter(BaseType.farming);
      expect(baseState.bases.every(
        (b) => b.baseType == BaseType.war || b.baseType == BaseType.farming,
      ), true);
    });

    test('toggling a selected type deselects it', () {
      baseState.toggleTypeFilter(BaseType.war);
      baseState.toggleTypeFilter(BaseType.war);
      expect(baseState.selectedTypes, isEmpty);
      // Back to just the home village default — 3 home village bases.
      expect(baseState.bases.length, 3);
    });

    test('village filter returns only home village bases', () {
      baseState.setVillageFilter(VillageType.home);
      expect(baseState.bases.length, 3);
      expect(
          baseState.bases.every((b) => b.villageType == VillageType.home),
          true);
    });

    test('village filter returns only builder base bases', () {
      baseState.setVillageFilter(VillageType.builder);
      expect(baseState.bases.length, 1);
      expect(baseState.bases.first.baseId, '3');
    });

    test('combined TH + type filter applies both', () {
      baseState.setTownHallFilter(15);
      baseState.toggleTypeFilter(BaseType.war);
      expect(baseState.bases.length, 1);
      expect(baseState.bases.first.baseId, '1');
    });

    test('clearing filters restores home village bases', () {
      baseState.setTownHallFilter(15);
      baseState.toggleTypeFilter(BaseType.war);
      expect(baseState.bases.length, 1);

      baseState.clearFilters();
      // clearFilters resets village to home — 3 home village bases shown.
      expect(baseState.bases.length, 3);
      expect(baseState.selectedTownHall, null);
      expect(baseState.selectedTypes, isEmpty);
      expect(baseState.selectedVillage, VillageType.home);
    });

    test('setTownHallFilter to null clears TH filter', () {
      baseState.setTownHallFilter(15);
      baseState.setTownHallFilter(null);
      // Village filter still active (home) — shows all 3 home village bases.
      expect(baseState.bases.length, 3);
    });
  });

  group('BaseState.setVillageFilter', () {
    setUp(() {
      when(mockBaseService.basesStream()).thenAnswer(
        (_) => Stream.value([
          makeBase(id: '1', townHallLevel: 15, villageType: VillageType.home),
          makeBase(id: '2', townHallLevel: 8, villageType: VillageType.builder),
        ]),
      );
      baseState = BaseState(baseService: mockBaseService);
      baseState.startListening();
    });

    test('switching to builder clears TH filter above 10', () {
      baseState.setTownHallFilter(15);
      expect(baseState.selectedTownHall, 15);

      baseState.setVillageFilter(VillageType.builder);
      expect(baseState.selectedTownHall, null);
    });

    test('switching to builder restores builder saved TH (null if never set)', () {
      baseState.setTownHallFilter(8);
      baseState.setVillageFilter(VillageType.builder);
      // Each village independently remembers its own TH; builder was never set.
      expect(baseState.selectedTownHall, null);
    });

    test('switching villages restores each village TH independently', () {
      baseState.setVillageFilter(VillageType.home);
      baseState.setTownHallFilter(12);
      baseState.setVillageFilter(VillageType.builder);
      baseState.setTownHallFilter(5);
      baseState.setVillageFilter(VillageType.home);
      expect(baseState.selectedTownHall, 12);
      baseState.setVillageFilter(VillageType.builder);
      expect(baseState.selectedTownHall, 5);
    });

    test('switching to home village does not clear TH filter', () {
      baseState.setTownHallFilter(12);
      baseState.setVillageFilter(VillageType.home);
      expect(baseState.selectedTownHall, 12);
    });

    test('setting village to null clears village filter', () {
      baseState.setVillageFilter(VillageType.home);
      baseState.setVillageFilter(null);
      expect(baseState.selectedVillage, null);
    });
  });

  group('BaseState sorting', () {
    setUp(() {
      when(mockBaseService.basesStream()).thenAnswer(
        (_) => Stream.value([
          makeBase(id: '1', upvoteCount: 10, saveCount: 5,
              createdAt: DateTime(2024, 1, 1)),
          makeBase(id: '2', upvoteCount: 50, saveCount: 20,
              createdAt: DateTime(2024, 1, 3)),
          makeBase(id: '3', upvoteCount: 5, saveCount: 30,
              createdAt: DateTime(2024, 1, 2)),
        ]),
      );
      baseState = BaseState(baseService: mockBaseService);
      baseState.startListening();
    });

    test('default sort is newest first', () {
      final ids = baseState.bases.map((b) => b.baseId).toList();
      expect(ids, ['2', '3', '1']);
    });

    test('mostUpvoted sort orders by upvote count descending', () {
      baseState.setSortOption(SortOption.mostUpvoted);
      final ids = baseState.bases.map((b) => b.baseId).toList();
      expect(ids, ['2', '1', '3']);
    });

    test('mostSaved sort orders by save count descending', () {
      baseState.setSortOption(SortOption.mostSaved);
      final ids = baseState.bases.map((b) => b.baseId).toList();
      expect(ids, ['3', '2', '1']);
    });

    test('changing sort option updates bases immediately', () {
      expect(baseState.sortBy, SortOption.newest);
      baseState.setSortOption(SortOption.mostUpvoted);
      expect(baseState.sortBy, SortOption.mostUpvoted);
    });
  });

  group('BaseState optimistic upvote', () {
    setUp(() {
      when(mockBaseService.basesStream()).thenAnswer(
        (_) => Stream.value([makeBase(id: '1', upvoteCount: 10)]),
      );
      when(mockBaseService.toggleUpvote(any, any, any))
          .thenAnswer((_) async {});
      baseState = BaseState(baseService: mockBaseService);
      baseState.startListening();
    });

    test('toggleUpvote adds baseId to upvotedBaseIds', () async {
      expect(baseState.isUpvoted('1'), false);
      await baseState.toggleUpvote('1', 'user-1');
      expect(baseState.isUpvoted('1'), true);
    });

    test('toggleUpvote removes baseId when already upvoted', () async {
      await baseState.toggleUpvote('1', 'user-1');
      expect(baseState.isUpvoted('1'), true);
      await baseState.toggleUpvote('1', 'user-1');
      expect(baseState.isUpvoted('1'), false);
    });

    test('toggleUpvote increments upvoteCount optimistically', () async {
      final before = baseState.bases.first.upvoteCount;
      await baseState.toggleUpvote('1', 'user-1');
      expect(baseState.bases.first.upvoteCount, before + 1);
    });

    test('toggleUpvote decrements upvoteCount when removing upvote', () async {
      await baseState.toggleUpvote('1', 'user-1');
      final afterUpvote = baseState.bases.first.upvoteCount;
      await baseState.toggleUpvote('1', 'user-1');
      expect(baseState.bases.first.upvoteCount, afterUpvote - 1);
    });

    test('toggleUpvote reverts on service failure', () async {
      when(mockBaseService.toggleUpvote(any, any, any))
          .thenThrow(Exception('network error'));

      await baseState.toggleUpvote('1', 'user-1');
      expect(baseState.isUpvoted('1'), false);
      expect(baseState.bases.first.upvoteCount, 10);
    });
  });

  group('BaseState optimistic save', () {
    setUp(() {
      when(mockBaseService.basesStream()).thenAnswer(
        (_) => Stream.value([makeBase(id: '1')]),
      );
      when(mockBaseService.toggleSave(any, any, any))
          .thenAnswer((_) async {});
      baseState = BaseState(baseService: mockBaseService);
      baseState.startListening();
    });

    test('toggleSave adds baseId to savedBaseIds', () async {
      expect(baseState.isSaved('1'), false);
      await baseState.toggleSave('1', 'user-1');
      expect(baseState.isSaved('1'), true);
    });

    test('toggleSave removes baseId when already saved', () async {
      await baseState.toggleSave('1', 'user-1');
      await baseState.toggleSave('1', 'user-1');
      expect(baseState.isSaved('1'), false);
    });

    test('toggleSave reverts on service failure', () async {
      when(mockBaseService.toggleSave(any, any, any))
          .thenThrow(Exception('network error'));

      await baseState.toggleSave('1', 'user-1');
      expect(baseState.isSaved('1'), false);
    });
  });

  group('BaseState.clearInteractions', () {
    setUp(() {
      when(mockBaseService.basesStream()).thenAnswer((_) => const Stream.empty());
      when(mockBaseService.getUpvotedBaseIds(any))
          .thenAnswer((_) async => {'base-1', 'base-2'});
      when(mockBaseService.getSavedBaseIds(any))
          .thenAnswer((_) async => {'base-3'});
      baseState = BaseState(baseService: mockBaseService);
    });

    test('clears upvoted and saved sets', () async {
      await baseState.loadUserInteractions('user-1');
      expect(baseState.isUpvoted('base-1'), true);
      expect(baseState.isSaved('base-3'), true);

      baseState.clearInteractions();

      expect(baseState.isUpvoted('base-1'), false);
      expect(baseState.isSaved('base-3'), false);
    });

    test('notifies listeners on clear', () async {
      await baseState.loadUserInteractions('user-1');

      var notified = false;
      baseState.addListener(() => notified = true);
      baseState.clearInteractions();

      expect(notified, true);
    });

    test('safe to call when already empty', () {
      expect(() => baseState.clearInteractions(), returnsNormally);
    });
  });

  group('BaseState.fetchBase', () {
    final cached = makeBase(id: 'cached-1');

    setUp(() {
      when(mockBaseService.basesStream())
          .thenAnswer((_) => Stream.value([cached]));
      when(mockBaseService.fetchBase(any))
          .thenAnswer((_) async => makeBase(id: 'remote-1'));
      baseState = BaseState(baseService: mockBaseService);
      baseState.startListening();
    });

    test('returns base from in-memory cache without hitting service', () async {
      final result = await baseState.fetchBase('cached-1');
      expect(result?.baseId, 'cached-1');
      verifyNever(mockBaseService.fetchBase(any));
    });

    test('falls back to service when base not in cache', () async {
      final result = await baseState.fetchBase('remote-1');
      expect(result?.baseId, 'remote-1');
      verify(mockBaseService.fetchBase('remote-1')).called(1);
    });

    test('returns null when service returns null', () async {
      when(mockBaseService.fetchBase('missing'))
          .thenAnswer((_) async => null);
      final result = await baseState.fetchBase('missing');
      expect(result, isNull);
    });
  });

  group('BaseState.clearError', () {
    test('clears error message', () async {
      when(mockBaseService.basesStream())
          .thenAnswer((_) => Stream.error(Exception('fail')));
      baseState = BaseState(baseService: mockBaseService);
      baseState.startListening();

      // Wait for the stream error to propagate.
      await Future.microtask(() {});

      expect(baseState.errorMessage, isNotNull);
      baseState.clearError();
      expect(baseState.errorMessage, null);
    });
  });

  group('BaseState.loadUserBases', () {
    setUp(() {
      when(mockBaseService.basesStream()).thenAnswer((_) => const Stream.empty());
      when(mockBaseService.fetchBasesByAuthor('user-1')).thenAnswer(
        (_) async => [
          makeBase(id: 'a', createdAt: DateTime(2024, 1, 2)),
          makeBase(id: 'b', createdAt: DateTime(2024, 1, 1)),
        ],
      );
      baseState = BaseState(baseService: mockBaseService);
    });

    test('populates userBases after loading', () async {
      await baseState.loadUserBases('user-1');
      expect(baseState.userBases.length, 2);
      expect(baseState.userBases.map((b) => b.baseId), containsAll(['a', 'b']));
    });

    test('sets userBasesLoading to false after loading', () async {
      await baseState.loadUserBases('user-1');
      expect(baseState.userBasesLoading, false);
    });

    test('userBases is empty before loading', () {
      expect(baseState.userBases, isEmpty);
    });

    test('non-fatal on service failure — keeps previous list', () async {
      await baseState.loadUserBases('user-1');
      expect(baseState.userBases.length, 2);

      when(mockBaseService.fetchBasesByAuthor(any))
          .thenThrow(Exception('network'));
      await baseState.loadUserBases('user-1');

      expect(baseState.userBases.length, 2); // unchanged
      expect(baseState.userBasesLoading, false);
    });
  });

  group('BaseState.getBase', () {
    setUp(() {
      when(mockBaseService.basesStream())
          .thenAnswer((_) => Stream.value([makeBase(id: 'live-1')]));
      baseState = BaseState(baseService: mockBaseService);
      baseState.startListening();
    });

    test('returns base from _allBases when present', () {
      expect(baseState.getBase('live-1')?.baseId, 'live-1');
    });

    test('returns null when base is not in memory', () {
      expect(baseState.getBase('missing'), isNull);
    });
  });

  group('BaseState.updateBase — patches all lists', () {
    late Base original;
    late Base updated;

    setUp(() {
      original = makeBase(id: '1', upvoteCount: 5);
      updated = makeBase(id: '1', upvoteCount: 5); // same id, different title possible

      when(mockBaseService.basesStream())
          .thenAnswer((_) => Stream.value([original]));
      when(mockBaseService.updateBase(any, any)).thenAnswer((_) async {});
      when(mockBaseService.fetchBase('1')).thenAnswer((_) async => updated);
      when(mockBaseService.fetchBasesByAuthor(any))
          .thenAnswer((_) async => [original]);
      when(mockBaseService.getSavedBaseIds(any))
          .thenAnswer((_) async => {'1'});
      when(mockBaseService.fetchBase('1')).thenAnswer((_) async => updated);

      baseState = BaseState(baseService: mockBaseService);
      baseState.startListening();
    });

    test('returns null on success', () async {
      final error = await baseState.updateBase('1', {'title': 'New'});
      expect(error, isNull);
    });

    test('updates base in _allBases (visible via getBase)', () async {
      await baseState.updateBase('1', {'title': 'New'});
      expect(baseState.getBase('1')?.baseId, '1');
      verify(mockBaseService.fetchBase('1')).called(1);
    });

    test('updates base in userBases', () async {
      await baseState.loadUserBases('user-1');
      await baseState.updateBase('1', {'title': 'New'});
      expect(baseState.userBases.first.baseId, '1');
    });

    test('returns error string on failure', () async {
      when(mockBaseService.updateBase(any, any))
          .thenThrow(Exception('network'));
      final error = await baseState.updateBase('1', {'title': 'New'});
      expect(error, isNotNull);
    });
  });

  group('BaseState.deleteBase — removes from all lists', () {
    setUp(() {
      when(mockBaseService.basesStream())
          .thenAnswer((_) => Stream.value([makeBase(id: '1')]));
      when(mockBaseService.deleteBase(any)).thenAnswer((_) async {});
      when(mockBaseService.fetchBasesByAuthor(any))
          .thenAnswer((_) async => [makeBase(id: '1')]);
      when(mockBaseService.getSavedBaseIds(any))
          .thenAnswer((_) async => {'1'});
      when(mockBaseService.fetchBase('1'))
          .thenAnswer((_) async => makeBase(id: '1'));

      baseState = BaseState(baseService: mockBaseService);
      baseState.startListening();
    });

    test('returns null on success', () async {
      final error = await baseState.deleteBase('1');
      expect(error, isNull);
    });

    test('removes base from allBases / filteredBases', () async {
      expect(baseState.bases.length, 1);
      await baseState.deleteBase('1');
      expect(baseState.bases, isEmpty);
    });

    test('removes base from userBases', () async {
      await baseState.loadUserBases('user-1');
      expect(baseState.userBases.length, 1);
      await baseState.deleteBase('1');
      expect(baseState.userBases, isEmpty);
    });

    test('removes base from savedBases and savedBaseIds', () async {
      await baseState.loadSavedBases('user-1');
      expect(baseState.savedBases.length, 1);
      expect(baseState.isSaved('1'), true);

      await baseState.deleteBase('1');

      expect(baseState.savedBases, isEmpty);
      expect(baseState.isSaved('1'), false);
    });

    test('notifies listeners after deletion', () async {
      var notified = false;
      baseState.addListener(() => notified = true);
      await baseState.deleteBase('1');
      expect(notified, true);
    });

    test('returns error string on failure', () async {
      when(mockBaseService.deleteBase(any)).thenThrow(Exception('network'));
      final error = await baseState.deleteBase('1');
      expect(error, isNotNull);
    });
  });

  group('BaseState upvote count propagates to userBases and savedBases', () {
    setUp(() {
      when(mockBaseService.basesStream()).thenAnswer(
        (_) => Stream.value([makeBase(id: '1', upvoteCount: 10)]),
      );
      when(mockBaseService.toggleUpvote(any, any, any))
          .thenAnswer((_) async {});
      when(mockBaseService.fetchBasesByAuthor(any))
          .thenAnswer((_) async => [makeBase(id: '1', upvoteCount: 10)]);
      when(mockBaseService.getSavedBaseIds(any))
          .thenAnswer((_) async => {'1'});
      when(mockBaseService.fetchBase('1'))
          .thenAnswer((_) async => makeBase(id: '1', upvoteCount: 10));

      baseState = BaseState(baseService: mockBaseService);
      baseState.startListening();
    });

    test('toggleUpvote increments count in userBases', () async {
      await baseState.loadUserBases('user-1');
      expect(baseState.userBases.first.upvoteCount, 10);

      await baseState.toggleUpvote('1', 'user-1');
      expect(baseState.userBases.first.upvoteCount, 11);
    });

    test('toggleUpvote increments count in savedBases', () async {
      await baseState.loadSavedBases('user-1');
      expect(baseState.savedBases.first.upvoteCount, 10);

      await baseState.toggleUpvote('1', 'user-1');
      expect(baseState.savedBases.first.upvoteCount, 11);
    });

    test('toggleUpvote reverts count in userBases on failure', () async {
      when(mockBaseService.toggleUpvote(any, any, any))
          .thenThrow(Exception('network'));
      await baseState.loadUserBases('user-1');

      await baseState.toggleUpvote('1', 'user-1');
      expect(baseState.userBases.first.upvoteCount, 10);
    });
  });
}
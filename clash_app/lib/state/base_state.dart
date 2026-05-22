import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/services/base_service.dart';

/// Sort options for the base browse list.
enum SortOption { newest, mostUpvoted, mostSaved }

/// Manages base browsing, filtering, and CRUD operations.
class BaseState extends ChangeNotifier {
  final BaseService _baseService;

  List<Base> _allBases = [];
  List<Base> _filteredBases = [];
  List<Base> _savedBases = [];
  List<Base> _userBases = [];
  Set<String> _upvotedBaseIds = {};
  Set<String> _savedBaseIds = {};
  Base? _selectedBase;

  bool _isLoading = false;
  bool _savedBasesLoading = false;
  bool _userBasesLoading = false;
  String? _errorMessage;

  int? _selectedTownHall;
  Set<BaseType> _selectedTypes = {};
  VillageType? _selectedVillage = VillageType.home;
  int? _savedHomeTownHall;
  int? _savedBuilderTownHall;
  SortOption _sortBy = SortOption.newest;
  double _homeCarouselScrollOffset = 0.0;
  double _builderCarouselScrollOffset = 0.0;

  StreamSubscription<List<Base>>? _basesSubscription;

  BaseState({BaseService? baseService})
      : _baseService = baseService ?? BaseService();

  // ── Getters ──────────────────────────────────────────────────────────────

  List<Base> get bases => _filteredBases;
  List<Base> get savedBases => _savedBases;
  List<Base> get userBases => _userBases;
  Set<String> get upvotedBaseIds => _upvotedBaseIds;
  Set<String> get savedBaseIds => _savedBaseIds;
  Base? get selectedBase => _selectedBase;
  bool get isLoading => _isLoading;
  bool get savedBasesLoading => _savedBasesLoading;
  bool get userBasesLoading => _userBasesLoading;
  String? get errorMessage => _errorMessage;
  int? get selectedTownHall => _selectedTownHall;
  Set<BaseType> get selectedTypes => _selectedTypes;
  VillageType? get selectedVillage => _selectedVillage;
  SortOption get sortBy => _sortBy;

  bool isUpvoted(String baseId) => _upvotedBaseIds.contains(baseId);
  bool isSaved(String baseId) => _savedBaseIds.contains(baseId);
  double getCarouselScrollOffset(VillageType village) =>
      village == VillageType.builder ? _builderCarouselScrollOffset : _homeCarouselScrollOffset;

  void saveCarouselScrollOffset(VillageType village, double offset) {
    if (village == VillageType.builder) {
      _builderCarouselScrollOffset = offset;
    } else {
      _homeCarouselScrollOffset = offset;
    }
  }

  // ── Stream subscription ───────────────────────────────────────────────────

  /// Starts listening to the Firestore bases collection.
  void startListening() {
    _isLoading = true;
    notifyListeners();
    _basesSubscription?.cancel();
    _basesSubscription = _baseService.basesStream().listen(
      (bases) {
        _allBases = bases;
        _applyFilters();
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (e) {
        _errorMessage = 'Failed to load bases. Please check your connection.';
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  /// Cancels the Firestore stream subscription.
  void stopListening() {
    _basesSubscription?.cancel();
  }

  // ── User interaction sets ─────────────────────────────────────────────────

  /// Loads which bases the user has upvoted and saved.
  Future<void> loadUserInteractions(String uid) async {
    try {
      _upvotedBaseIds = await _baseService.getUpvotedBaseIds(uid);
      _savedBaseIds = await _baseService.getSavedBaseIds(uid);
      notifyListeners();
    } catch (e) {
      debugPrint('BaseState.loadUserInteractions error: $e');
    }
  }

  /// Clears all user interaction sets — call on sign-out.
  void clearInteractions() {
    _upvotedBaseIds = {};
    _savedBaseIds = {};
    _savedBases = [];
    _userBases = [];
    notifyListeners();
  }

  /// Fetches the full [Base] objects for every base the user has saved.
  /// Re-fetches the saved ID set first so the list is always current.
  Future<void> loadSavedBases(String uid) async {
    _savedBasesLoading = true;
    notifyListeners();
    try {
      // Refresh the ID set (no composite index needed — single where clause).
      _savedBaseIds = await _baseService.getSavedBaseIds(uid);
      // Fetch each base (cache-first via fetchBase).
      final results = await Future.wait(
        _savedBaseIds.map((id) => _baseService.fetchBase(id)),
      );
      _savedBases = results.whereType<Base>().toList();
    } catch (e) {
      debugPrint('BaseState.loadSavedBases error: $e');
    }
    _savedBasesLoading = false;
    notifyListeners();
  }

  /// Fetches all bases submitted by [uid], most recent first.
  Future<void> loadUserBases(String uid) async {
    _userBasesLoading = true;
    notifyListeners();
    try {
      _userBases = await _baseService.fetchBasesByAuthor(uid);
    } catch (e) {
      debugPrint('BaseState.loadUserBases error: $e');
    }
    _userBasesLoading = false;
    notifyListeners();
  }

  /// Returns the live [Base] from the in-memory list, or null if not loaded.
  Base? getBase(String baseId) => _allBases.cast<Base?>().firstWhere(
        (b) => b?.baseId == baseId,
        orElse: () => null,
      );

  /// Returns a [Base] by ID, using the in-memory cache when available.
  Future<Base?> fetchBase(String baseId) async {
    final cached = _allBases.cast<Base?>().firstWhere(
      (b) => b?.baseId == baseId,
      orElse: () => null,
    );
    if (cached != null) return cached;
    return _baseService.fetchBase(baseId);
  }

  // ── Filtering ─────────────────────────────────────────────────────────────

  /// Sets the active town hall filter and reapplies filters.
  void setTownHallFilter(int? level) {
    _selectedTownHall = level;
    _applyFilters();
    notifyListeners();
  }

  /// Toggles a base type filter on/off and reapplies filters.
  void toggleTypeFilter(BaseType type) {
    if (_selectedTypes.contains(type)) {
      _selectedTypes.remove(type);
    } else {
      _selectedTypes.add(type);
    }
    _applyFilters();
    notifyListeners();
  }

  /// Switches village filter and remembers the TH selection for each village separately.
  void setVillageFilter(VillageType? village) {
    final currentIsBuilder = _selectedVillage == VillageType.builder;
    if (currentIsBuilder) {
      _savedBuilderTownHall = _selectedTownHall;
    } else {
      _savedHomeTownHall = _selectedTownHall;
    }
    _selectedVillage = village;
    _selectedTownHall = village == VillageType.builder
        ? _savedBuilderTownHall
        : _savedHomeTownHall;
    _applyFilters();
    notifyListeners();
  }

  /// Sets the sort order and reapplies filters.
  void setSortOption(SortOption option) {
    _sortBy = option;
    _applyFilters();
    notifyListeners();
  }

  /// Clears all active filters and sort back to defaults.
  void clearFilters() {
    _selectedTownHall = null;
    _selectedTypes = {};
    _selectedVillage = VillageType.home;
    _sortBy = SortOption.newest;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    var result = List<Base>.from(_allBases);

    if (_selectedVillage != null) {
      result = result.where((b) => b.villageType == _selectedVillage).toList();
    }
    if (_selectedTownHall != null) {
      result =
          result.where((b) => b.townHallLevel == _selectedTownHall).toList();
    }
    if (_selectedTypes.isNotEmpty) {
      result = result.where((b) => _selectedTypes.contains(b.baseType)).toList();
    }

    switch (_sortBy) {
      case SortOption.newest:
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case SortOption.mostUpvoted:
        result.sort((a, b) => b.upvoteCount.compareTo(a.upvoteCount));
      case SortOption.mostSaved:
        result.sort((a, b) => b.saveCount.compareTo(a.saveCount));
    }

    _filteredBases = result;
  }

  // ── CRUD ──────────────────────────────────────────────────────────────────

  /// Submits a new base. Returns null on success, error string on failure.
  Future<String?> submitBase(Base base) async {
    try {
      await _baseService.createBase(base);
      return null;
    } catch (e) {
      debugPrint('BaseState.submitBase error: $e');
      return 'Failed to submit base. Please try again.';
    }
  }

  /// Updates an existing base. Fetches the fresh doc afterwards so all
  /// in-memory lists reflect the new values immediately.
  Future<String?> updateBase(
      String baseId, Map<String, dynamic> updates) async {
    try {
      await _baseService.updateBase(baseId, updates);
      final updated = await _baseService.fetchBase(baseId);
      if (updated != null) {
        _patchInList(_allBases, baseId, (_) => updated);
        _patchInList(_userBases, baseId, (_) => updated);
        _patchInList(_savedBases, baseId, (_) => updated);
        _applyFilters();
        notifyListeners();
      }
      return null;
    } catch (e) {
      debugPrint('BaseState.updateBase error: $e');
      return 'Failed to update base. Please try again.';
    }
  }

  /// Deletes a base and removes it from all in-memory lists immediately.
  Future<String?> deleteBase(String baseId) async {
    try {
      await _baseService.deleteBase(baseId);
      _allBases.removeWhere((b) => b.baseId == baseId);
      _userBases.removeWhere((b) => b.baseId == baseId);
      _savedBases.removeWhere((b) => b.baseId == baseId);
      _savedBaseIds.remove(baseId);
      _applyFilters();
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('BaseState.deleteBase error: $e');
      return 'Failed to delete base. Please try again.';
    }
  }

  /// Toggles the upvote for [baseId] by [userId].
  /// Uses optimistic update — local state changes immediately.
  Future<void> toggleUpvote(String baseId, String userId) async {
    final wasUpvoted = _upvotedBaseIds.contains(baseId);

    // Optimistic update.
    if (wasUpvoted) {
      _upvotedBaseIds.remove(baseId);
    } else {
      _upvotedBaseIds.add(baseId);
    }
    _updateBaseCount(baseId, upvoteDelta: wasUpvoted ? -1 : 1);
    notifyListeners();

    try {
      await _baseService.toggleUpvote(baseId, userId, wasUpvoted);
    } catch (e) {
      debugPrint('BaseState.toggleUpvote error: $e');
      // Revert on failure.
      if (wasUpvoted) {
        _upvotedBaseIds.add(baseId);
      } else {
        _upvotedBaseIds.remove(baseId);
      }
      _updateBaseCount(baseId, upvoteDelta: wasUpvoted ? 1 : -1);
      notifyListeners();
    }
  }

  /// Toggles the saved state for [baseId] by [userId].
  Future<void> toggleSave(String baseId, String userId) async {
    final wasSaved = _savedBaseIds.contains(baseId);

    // Optimistic update of ID set.
    if (wasSaved) {
      _savedBaseIds.remove(baseId);
      _savedBases.removeWhere((b) => b.baseId == baseId);
    } else {
      _savedBaseIds.add(baseId);
      // The full Base object is added to _savedBases on next loadSavedBases call.
    }
    notifyListeners();

    try {
      await _baseService.toggleSave(baseId, userId, wasSaved);
    } catch (e) {
      debugPrint('BaseState.toggleSave error: $e');
      // Revert on failure.
      if (wasSaved) {
        _savedBaseIds.add(baseId);
      } else {
        _savedBaseIds.remove(baseId);
      }
      notifyListeners();
    }
  }

  /// Applies [updater] to the first base matching [baseId] in [list].
  void _patchInList(List<Base> list, String baseId, Base Function(Base) updater) {
    final i = list.indexWhere((b) => b.baseId == baseId);
    if (i != -1) list[i] = updater(list[i]);
  }

  /// Updates the upvote count in every in-memory list that holds [baseId].
  void _updateBaseCount(String baseId, {int upvoteDelta = 0}) {
    Base patch(Base b) => b.copyWith(upvoteCount: b.upvoteCount + upvoteDelta);
    _patchInList(_allBases, baseId, patch);
    _patchInList(_userBases, baseId, patch);
    _patchInList(_savedBases, baseId, patch);
    _applyFilters();
  }

  /// Clears the current error message.
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _basesSubscription?.cancel();
    super.dispose();
  }
}
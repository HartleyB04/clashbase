import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/base.dart';

/// Handles all Firestore operations for bases, upvotes, and saves.
class BaseService {
  final FirebaseFirestore _firestore;

  BaseService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _bases =>
      _firestore.collection('bases');

  /// Real-time stream of all bases ordered by creation date.
  Stream<List<Base>> basesStream() {
    return _bases
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Base.fromJson(d.data())).toList());
  }

  /// Creates a new base document in Firestore.
  Future<void> createBase(Base base) async {
    await _bases.doc(base.baseId).set(base.toJson());
  }

  /// Updates specific fields on an existing base document.
  Future<void> updateBase(String baseId, Map<String, dynamic> updates) async {
    await _bases.doc(baseId).update(updates);
  }

  /// Deletes a base document.
  Future<void> deleteBase(String baseId) async {
    await _bases.doc(baseId).delete();
  }

  /// Fetches a single base by ID. Returns null if not found.
  Future<Base?> fetchBase(String baseId) async {
    final doc = await _bases.doc(baseId).get();
    if (!doc.exists) return null;
    return Base.fromJson(doc.data()!);
  }

  /// Fetches all bases submitted by [uid], sorted newest first.
  Future<List<Base>> fetchBasesByAuthor(String uid) async {
    final snap =
        await _bases.where('authorId', isEqualTo: uid).get();
    final list = snap.docs.map((d) => Base.fromJson(d.data())).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Returns the set of base IDs that [uid] has upvoted.
  Future<Set<String>> getUpvotedBaseIds(String uid) async {
    final snap = await _firestore
        .collection('upvotes')
        .where('userId', isEqualTo: uid)
        .get();
    return snap.docs.map((d) => d.data()['baseId'] as String).toSet();
  }

  /// Returns the set of base IDs that [uid] has saved.
  Future<Set<String>> getSavedBaseIds(String uid) async {
    final snap = await _firestore
        .collection('savedBases')
        .where('userId', isEqualTo: uid)
        .get();
    return snap.docs.map((d) => d.data()['baseId'] as String).toSet();
  }

  /// Fetches the full [Base] objects for every base [uid] has saved,
  /// ordered most-recently-saved first.
  Future<List<Base>> fetchSavedBases(String uid) async {
    final savedSnap = await _firestore
        .collection('savedBases')
        .where('userId', isEqualTo: uid)
        .orderBy('savedAt', descending: true)
        .get();

    final ids =
        savedSnap.docs.map((d) => d.data()['baseId'] as String).toList();
    if (ids.isEmpty) return [];

    final baseSnaps =
        await Future.wait(ids.map((id) => _bases.doc(id).get()));
    return baseSnaps
        .where((d) => d.exists)
        .map((d) => Base.fromJson(d.data()!))
        .toList();
  }

  /// Toggles an upvote for [baseId] by [userId].
  Future<void> toggleUpvote(String baseId, String userId, bool wasUpvoted) async {
    final docId = '${userId}_$baseId';
    final upvoteRef = _firestore.collection('upvotes').doc(docId);
    final baseRef = _bases.doc(baseId);

    await _firestore.runTransaction((tx) async {
      if (wasUpvoted) {
        tx.delete(upvoteRef);
        tx.update(baseRef, {'upvoteCount': FieldValue.increment(-1)});
      } else {
        tx.set(upvoteRef, {'userId': userId, 'baseId': baseId, 'createdAt': FieldValue.serverTimestamp()});
        tx.update(baseRef, {'upvoteCount': FieldValue.increment(1)});
      }
    });
  }

  /// Toggles a save for [baseId] by [userId].
  Future<void> toggleSave(String baseId, String userId, bool wasSaved) async {
    final docId = '${userId}_$baseId';
    final saveRef = _firestore.collection('savedBases').doc(docId);
    final baseRef = _bases.doc(baseId);

    await _firestore.runTransaction((tx) async {
      if (wasSaved) {
        tx.delete(saveRef);
        tx.update(baseRef, {'saveCount': FieldValue.increment(-1)});
      } else {
        tx.set(saveRef, {'userId': userId, 'baseId': baseId, 'savedAt': FieldValue.serverTimestamp()});
        tx.update(baseRef, {'saveCount': FieldValue.increment(1)});
      }
    });
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_user.dart';

/// Handles all Firebase Auth and user document operations.
class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  /// Stream of Firebase Auth state changes.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Signs in with [email] and [password]. Returns the [AppUser] on success.
  Future<AppUser> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return getUser(credential.user!.uid);
  }

  /// Creates a new Firebase Auth account and Firestore user document.
  Future<AppUser> signUp(String email, String password, String username) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = credential.user!.uid;
    final user = AppUser(
      uid: uid,
      username: username.trim(),
      displayName: username.trim(),
      totalUpvotes: 0,
      baseCount: 0,
      createdAt: DateTime.now(),
    );
    await _firestore.collection('users').doc(uid).set(user.toJson());
    return user;
  }

  /// Signs out the current user.
  Future<void> signOut() => _auth.signOut();

  /// Fetches the [AppUser] document for the given [uid].
  Future<AppUser> getUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    return AppUser.fromJson(doc.data()!);
  }
}
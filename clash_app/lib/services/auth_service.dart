import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:clash_app/models/app_user.dart';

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
  /// Throws [UsernameAlreadyTakenException] if the username is taken.
  Future<AppUser> signUp(String email, String password, String username) async {
    // Check username uniqueness before creating the auth account.
    final isTaken = await isUsernameTaken(username.trim().toLowerCase());
    if (isTaken) throw const UsernameAlreadyTakenException();

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = credential.user!.uid;

    final user = AppUser(
      uid: uid,
      username: username.trim().toLowerCase(),
      displayName: username.trim(),
      createdAt: DateTime.now(),
    );

    // Write user doc and username reservation atomically.
    final batch = _firestore.batch();
    batch.set(_firestore.collection('users').doc(uid), user.toJson());
    // Reserve the username in a separate collection for fast uniqueness checks.
    batch.set(
      _firestore.collection('usernames').doc(username.trim().toLowerCase()),
      {'uid': uid},
    );
    await batch.commit();

    // Send verification email immediately after account creation.
    await credential.user?.sendEmailVerification();

    return user;
  }

  /// Sends a verification email to the currently signed-in user.
  Future<void> sendEmailVerification() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  /// Reloads the Firebase Auth user and returns the fresh emailVerified flag.
  Future<bool> reloadAndCheckVerified() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  /// Whether the current Firebase user has verified their email.
  bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;

  /// The email address of the currently signed-in Firebase user.
  String? get currentUserEmail => _auth.currentUser?.email;

  /// Signs out the current user.
  Future<void> signOut() => _auth.signOut();

  /// Fetches the [AppUser] document for the given [uid].
  Future<AppUser> getUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    return AppUser.fromJson(doc.data()!);
  }

  /// Returns true if [username] is already taken.
  Future<bool> isUsernameTaken(String username) async {
    final doc = await _firestore
        .collection('usernames')
        .doc(username.toLowerCase())
        .get();
    return doc.exists;
  }
}

/// Thrown when a username is already taken during registration.
class UsernameAlreadyTakenException implements Exception {
  const UsernameAlreadyTakenException();

  @override
  String toString() => 'That username is already taken.';
}
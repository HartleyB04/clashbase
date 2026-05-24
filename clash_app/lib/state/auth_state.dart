import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';
import 'package:clash_app/services/auth_service.dart';

/// Manages authentication state for the entire app.
/// Listens to Firebase Auth stream and exposes the current user.
class AuthState extends ChangeNotifier {
  final AuthService _authService;

  AppUser? _currentUser;
  bool _isLoading = false;
  bool _isInitializing = true;
  String? _errorMessage;

  AuthState({AuthService? authService})
      : _authService = authService ?? AuthService();

  /// The currently signed-in user, or null if not authenticated.
  AppUser? get currentUser => _currentUser;

  /// Whether an auth operation is in progress.
  bool get isLoading => _isLoading;

  /// Error message from the last failed auth operation.
  String? get errorMessage => _errorMessage;

  /// Whether a user is currently signed in.
  bool get isAuthenticated => _currentUser != null;

  /// Whether the signed-in user has verified their email address.
  bool get isEmailVerified => _authService.isEmailVerified;

  /// The email address of the currently signed-in user, if any.
  String? get currentEmail => _authService.currentUserEmail;

  /// Sends a verification email to the current user.
  Future<void> sendVerificationEmail() async {
    try {
      await _authService.sendEmailVerification();
    } catch (_) {
      // Silently ignore — the UI handles retry via the resend button.
    }
  }

  /// Reloads the Firebase Auth token and notifies listeners so GoRouter
  /// re-evaluates the redirect. Returns true if now verified.
  Future<bool> reloadForVerification() async {
    final verified = await _authService.reloadAndCheckVerified();
    notifyListeners();
    return verified;
  }

  /// True until the first Firebase auth event has been fully processed.
  bool get isInitializing => _isInitializing;

  /// Called by main.dart once the first auth event resolves.
  void markInitialized() {
    if (!_isInitializing) return;
    _isInitializing = false;
    notifyListeners();
  }

  /// Stream of Firebase Auth state changes — used by GoRouter to redirect.
  Stream<User?> get authStateChanges => _authService.authStateChanges;

  /// Signs in with [email] and [password].
  /// Sets [errorMessage] on failure.
  Future<void> signIn(String email, String password) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      _currentUser = await _authService.signIn(email, password);
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapFirebaseError(e.code);
    } catch (_) {
      _errorMessage = 'An unexpected error occurred. Please try again.';
    } finally {
      _setLoading(false);
    }
  }

  /// Registers a new account with [email], [password], and [username].
  Future<void> signUp(String email, String password, String username) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      _currentUser = await _authService.signUp(email, password, username);
    } on UsernameAlreadyTakenException {
      _errorMessage = 'That username is already taken. Please choose another.';
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapFirebaseError(e.code);
    } catch (_) {
      _errorMessage = 'An unexpected error occurred. Please try again.';
    } finally {
      _setLoading(false);
    }
  }

  /// Signs out the current user and clears local state.
  Future<void> signOut() async {
    await _authService.signOut();
    _currentUser = null;
    notifyListeners();
  }

  /// Loads the [AppUser] profile for a signed-in Firebase user.
  Future<void> loadUser(String uid) async {
    try {
      _currentUser = await _authService.getUser(uid);
      notifyListeners();
    } catch (e) {
      debugPrint('AuthState.loadUser error: $e');
    }
  }

  /// Fetches any user's public profile by UID.
  Future<AppUser?> fetchUser(String uid) async {
    try {
      return await _authService.getUser(uid);
    } catch (e) {
      debugPrint('AuthState.fetchUser error: $e');
      return null;
    }
  }

  /// Clears the current error message.
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  /// Maps Firebase error codes to user-friendly messages.
  String _mapFirebaseError(String code) {
    switch (code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
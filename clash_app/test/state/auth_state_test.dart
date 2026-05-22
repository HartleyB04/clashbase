import 'package:clash_app/models/app_user.dart';
import 'package:clash_app/services/auth_service.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'auth_state_test.mocks.dart';

@GenerateMocks([AuthService])
void main() {
  late MockAuthService mockAuthService;
  late AuthState authState;

  final testUser = AppUser(
    uid: 'test-uid-123',
    username: 'testuser',
    displayName: 'testuser',
    createdAt: DateTime(2024),
  );

  setUp(() {
    mockAuthService = MockAuthService();
    when(mockAuthService.authStateChanges)
        .thenAnswer((_) => const Stream.empty());
    authState = AuthState(authService: mockAuthService);
  });

  group('AuthState initial state', () {
    test('starts unauthenticated with no errors', () {
      expect(authState.isAuthenticated, false);
      expect(authState.currentUser, null);
      expect(authState.isLoading, false);
      expect(authState.errorMessage, null);
    });
  });

  group('AuthState.signIn', () {
    test('sets isLoading true during sign in then false after', () async {
      when(mockAuthService.signIn(any, any)).thenAnswer((_) async {
        await Future.delayed(const Duration(milliseconds: 10));
        return testUser;
      });

      final future = authState.signIn('test@test.com', 'password123');
      expect(authState.isLoading, true);
      await future;
      expect(authState.isLoading, false);
    });

    test('sets currentUser on successful sign in', () async {
      when(mockAuthService.signIn(any, any)).thenAnswer((_) async => testUser);

      await authState.signIn('test@test.com', 'password123');

      expect(authState.currentUser, testUser);
      expect(authState.isAuthenticated, true);
      expect(authState.errorMessage, null);
    });

    test('sets error on wrong password', () async {
      when(mockAuthService.signIn(any, any))
          .thenThrow(FirebaseAuthException(code: 'wrong-password'));

      await authState.signIn('test@test.com', 'wrongpassword');

      expect(authState.currentUser, null);
      expect(authState.isAuthenticated, false);
      expect(authState.errorMessage, 'Incorrect email or password.');
    });

    test('sets error on invalid credential', () async {
      when(mockAuthService.signIn(any, any))
          .thenThrow(FirebaseAuthException(code: 'invalid-credential'));

      await authState.signIn('test@test.com', 'wrongpassword');

      expect(authState.errorMessage, 'Incorrect email or password.');
    });

    test('sets error on user not found', () async {
      when(mockAuthService.signIn(any, any))
          .thenThrow(FirebaseAuthException(code: 'user-not-found'));

      await authState.signIn('nobody@test.com', 'password123');

      expect(authState.errorMessage, 'Incorrect email or password.');
    });

    test('sets error on network failure', () async {
      when(mockAuthService.signIn(any, any))
          .thenThrow(FirebaseAuthException(code: 'network-request-failed'));

      await authState.signIn('test@test.com', 'password123');

      expect(authState.errorMessage,
          'No internet connection. Please check your network.');
    });

    test('sets error on too many requests', () async {
      when(mockAuthService.signIn(any, any))
          .thenThrow(FirebaseAuthException(code: 'too-many-requests'));

      await authState.signIn('test@test.com', 'password123');

      expect(authState.errorMessage,
          'Too many attempts. Please wait a moment and try again.');
    });

    test('sets generic error on unknown exception', () async {
      when(mockAuthService.signIn(any, any)).thenThrow(Exception('unknown'));

      await authState.signIn('test@test.com', 'password123');

      expect(authState.errorMessage,
          'An unexpected error occurred. Please try again.');
    });

    test('does not set currentUser on failure', () async {
      when(mockAuthService.signIn(any, any))
          .thenThrow(FirebaseAuthException(code: 'wrong-password'));

      await authState.signIn('test@test.com', 'wrong');

      expect(authState.currentUser, null);
      expect(authState.isAuthenticated, false);
    });
  });

  group('AuthState.signUp', () {
    test('sets currentUser on successful registration', () async {
      when(mockAuthService.signUp(any, any, any))
          .thenAnswer((_) async => testUser);

      await authState.signUp('test@test.com', 'password123', 'testuser');

      expect(authState.currentUser, testUser);
      expect(authState.isAuthenticated, true);
      expect(authState.errorMessage, null);
    });

    test('sets error when email already in use', () async {
      when(mockAuthService.signUp(any, any, any))
          .thenThrow(FirebaseAuthException(code: 'email-already-in-use'));

      await authState.signUp('taken@test.com', 'password123', 'testuser');

      expect(authState.errorMessage,
          'An account with this email already exists.');
      expect(authState.isAuthenticated, false);
    });

    test('sets error when username is already taken', () async {
      when(mockAuthService.signUp(any, any, any))
          .thenThrow(const UsernameAlreadyTakenException());

      await authState.signUp('test@test.com', 'password123', 'takenuser');

      expect(authState.errorMessage,
          'That username is already taken. Please choose another.');
      expect(authState.isAuthenticated, false);
    });

    test('sets error on weak password', () async {
      when(mockAuthService.signUp(any, any, any))
          .thenThrow(FirebaseAuthException(code: 'weak-password'));

      await authState.signUp('test@test.com', '123', 'testuser');

      expect(authState.errorMessage, 'Password must be at least 6 characters.');
    });

    test('sets error on invalid email', () async {
      when(mockAuthService.signUp(any, any, any))
          .thenThrow(FirebaseAuthException(code: 'invalid-email'));

      await authState.signUp('notanemail', 'password123', 'testuser');

      expect(authState.errorMessage,
          'Please enter a valid email address.');
    });

    test('sets error on network failure during signup', () async {
      when(mockAuthService.signUp(any, any, any))
          .thenThrow(FirebaseAuthException(code: 'network-request-failed'));

      await authState.signUp('test@test.com', 'password123', 'testuser');

      expect(authState.errorMessage,
          'No internet connection. Please check your network.');
    });

    test('isLoading is false after failed signup', () async {
      when(mockAuthService.signUp(any, any, any))
          .thenThrow(FirebaseAuthException(code: 'email-already-in-use'));

      await authState.signUp('test@test.com', 'password123', 'testuser');

      expect(authState.isLoading, false);
    });
  });

  group('AuthState.signOut', () {
    test('clears currentUser on sign out', () async {
      when(mockAuthService.signIn(any, any)).thenAnswer((_) async => testUser);
      when(mockAuthService.signOut()).thenAnswer((_) async {});

      await authState.signIn('test@test.com', 'password123');
      expect(authState.isAuthenticated, true);

      await authState.signOut();

      expect(authState.currentUser, null);
      expect(authState.isAuthenticated, false);
    });

    test('isLoading remains false after sign out', () async {
      when(mockAuthService.signOut()).thenAnswer((_) async {});
      await authState.signOut();
      expect(authState.isLoading, false);
    });
  });

  group('AuthState.clearError', () {
    test('clears errorMessage after a failed sign in', () async {
      when(mockAuthService.signIn(any, any))
          .thenThrow(FirebaseAuthException(code: 'wrong-password'));

      await authState.signIn('test@test.com', 'wrong');
      expect(authState.errorMessage, isNotNull);

      authState.clearError();
      expect(authState.errorMessage, null);
    });

    test('clearError is safe to call when no error exists', () {
      expect(() => authState.clearError(), returnsNormally);
      expect(authState.errorMessage, null);
    });
  });

  group('AuthState.currentEmail', () {
    test('returns email from service when signed in', () {
      when(mockAuthService.currentUserEmail).thenReturn('test@example.com');
      expect(authState.currentEmail, 'test@example.com');
    });

    test('returns null when no user is signed in', () {
      when(mockAuthService.currentUserEmail).thenReturn(null);
      expect(authState.currentEmail, null);
    });
  });

  group('AuthState.isEmailVerified', () {
    test('returns false when service reports unverified', () {
      when(mockAuthService.isEmailVerified).thenReturn(false);
      expect(authState.isEmailVerified, false);
    });

    test('returns true when service reports verified', () {
      when(mockAuthService.isEmailVerified).thenReturn(true);
      expect(authState.isEmailVerified, true);
    });
  });

  group('AuthState.reloadForVerification', () {
    test('returns false and notifies when not yet verified', () async {
      when(mockAuthService.reloadAndCheckVerified()).thenAnswer((_) async => false);

      var notified = false;
      authState.addListener(() => notified = true);

      final result = await authState.reloadForVerification();

      expect(result, false);
      expect(notified, true);
    });

    test('returns true and notifies when verified', () async {
      when(mockAuthService.reloadAndCheckVerified()).thenAnswer((_) async => true);

      var notified = false;
      authState.addListener(() => notified = true);

      final result = await authState.reloadForVerification();

      expect(result, true);
      expect(notified, true);
    });
  });

  group('AuthState.sendVerificationEmail', () {
    test('calls service sendEmailVerification', () async {
      when(mockAuthService.sendEmailVerification()).thenAnswer((_) async {});

      await authState.sendVerificationEmail();

      verify(mockAuthService.sendEmailVerification()).called(1);
    });

    test('does not throw when service throws', () async {
      when(mockAuthService.sendEmailVerification()).thenThrow(Exception('error'));

      expect(() => authState.sendVerificationEmail(), returnsNormally);
    });
  });
}
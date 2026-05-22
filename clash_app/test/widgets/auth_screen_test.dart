import 'dart:async';

import 'package:clash_app/models/app_user.dart';
import 'package:clash_app/screens/auth/login_screen.dart';
import 'package:clash_app/screens/auth/register_screen.dart';
import 'package:clash_app/screens/auth/verify_email_screen.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import '../state/auth_state_test.mocks.dart';

// ---------------------------------------------------------------------------
// Shared test data
// ---------------------------------------------------------------------------

final _user = AppUser(
  uid: 'test-uid',
  username: 'testuser',
  displayName: 'Test User',
  createdAt: DateTime(2024),
);

// ---------------------------------------------------------------------------
// Helper
// ---------------------------------------------------------------------------

Widget _buildApp({
  required MockAuthService mockAuthService,
  String initialRoute = '/login',
}) {
  final authState = AuthState(authService: mockAuthService);

  final router = GoRouter(
    initialLocation: initialRoute,
    routes: [
      GoRoute(path: '/login',        builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register',     builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/verify-email', builder: (_, _) => const VerifyEmailScreen()),
      GoRoute(path: '/home',         builder: (_, _) => const Scaffold(body: Text('Home'))),
    ],
  );

  return ChangeNotifierProvider.value(
    value: authState,
    child: MaterialApp.router(routerConfig: router),
  );
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  late MockAuthService mockAuthService;

  setUp(() {
    mockAuthService = MockAuthService();
    when(mockAuthService.authStateChanges)
        .thenAnswer((_) => const Stream.empty());
    when(mockAuthService.currentUserEmail).thenReturn(null);
    when(mockAuthService.isEmailVerified).thenReturn(false);
  });

  // -------------------------------------------------------------------------
  // LoginScreen
  // -------------------------------------------------------------------------

  group('LoginScreen', () {
    testWidgets('renders Clash Base title', (tester) async {
      await tester.pumpWidget(_buildApp(mockAuthService: mockAuthService));
      await tester.pump();

      expect(find.text('Clash Base'), findsOneWidget);
    });

    testWidgets('renders email and password fields', (tester) async {
      await tester.pumpWidget(_buildApp(mockAuthService: mockAuthService));
      await tester.pump();

      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.widgetWithIcon(TextFormField, Icons.email_outlined), findsOneWidget);
      expect(find.widgetWithIcon(TextFormField, Icons.lock_outlined), findsOneWidget);
    });

    testWidgets('renders Sign in button', (tester) async {
      await tester.pumpWidget(_buildApp(mockAuthService: mockAuthService));
      await tester.pump();

      expect(find.text('Sign in'), findsOneWidget);
    });

    testWidgets('shows validation error when email is empty', (tester) async {
      await tester.pumpWidget(_buildApp(mockAuthService: mockAuthService));
      await tester.pump();

      await tester.tap(find.text('Sign in'));
      await tester.pump();

      expect(find.text('Email is required'), findsOneWidget);
    });

    testWidgets('shows validation error when password is empty', (tester) async {
      await tester.pumpWidget(_buildApp(mockAuthService: mockAuthService));
      await tester.pump();

      await tester.enterText(find.byType(TextFormField).first, 'test@example.com');
      await tester.tap(find.text('Sign in'));
      await tester.pump();

      expect(find.text('Password is required'), findsOneWidget);
    });

    testWidgets('shows validation error for invalid email format', (tester) async {
      await tester.pumpWidget(_buildApp(mockAuthService: mockAuthService));
      await tester.pump();

      await tester.enterText(find.byType(TextFormField).first, 'notanemail');
      await tester.tap(find.text('Sign in'));
      await tester.pump();

      expect(find.text('Enter a valid email address'), findsOneWidget);
    });

    testWidgets('password visibility toggle shows and hides password',
        (tester) async {
      await tester.pumpWidget(_buildApp(mockAuthService: mockAuthService));
      await tester.pump();

      // Initially obscured — visibility icon shown.
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();

      // Now unobscured — visibility_off icon shown.
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    });

    testWidgets('calls signIn with entered credentials', (tester) async {
      when(mockAuthService.signIn(any, any)).thenAnswer((_) async => _user);

      await tester.pumpWidget(_buildApp(mockAuthService: mockAuthService));
      await tester.pump();

      await tester.enterText(find.byType(TextFormField).first, 'test@example.com');
      await tester.enterText(find.byType(TextFormField).last, 'password123');
      await tester.tap(find.text('Sign in'));
      await tester.pump(); // signIn starts
      await tester.pump(); // signIn completes

      verify(mockAuthService.signIn('test@example.com', 'password123')).called(1);
    });

    testWidgets('shows loading indicator while signing in', (tester) async {
      // Never-completing future keeps auth in the loading state.
      when(mockAuthService.signIn(any, any))
          .thenAnswer((_) => Completer<AppUser>().future);

      await tester.pumpWidget(_buildApp(mockAuthService: mockAuthService));
      await tester.pump();

      await tester.enterText(find.byType(TextFormField).first, 'test@example.com');
      await tester.enterText(find.byType(TextFormField).last, 'password123');
      await tester.tap(find.text('Sign in'));
      await tester.pump(); // loading state begins

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      // Button label is replaced by the spinner — 'Sign in' text is gone.
      expect(find.text('Sign in'), findsNothing);
    });

    testWidgets('shows snackbar when sign-in fails', (tester) async {
      when(mockAuthService.signIn(any, any))
          .thenThrow(FirebaseAuthException(code: 'wrong-password'));

      await tester.pumpWidget(_buildApp(mockAuthService: mockAuthService));
      await tester.pump();

      await tester.enterText(find.byType(TextFormField).first, 'test@example.com');
      await tester.enterText(find.byType(TextFormField).last, 'wrongpassword');
      await tester.tap(find.text('Sign in'));
      await tester.pump(); // signIn completes (throws)
      await tester.pump(); // snackbar renders

      expect(find.text('Incorrect email or password.'), findsOneWidget);
    });
  });

  // -------------------------------------------------------------------------
  // RegisterScreen
  // -------------------------------------------------------------------------

  group('RegisterScreen', () {
    testWidgets('renders all four form fields', (tester) async {
      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/register'));
      await tester.pump();

      expect(find.byType(TextFormField), findsNWidgets(4));
    });

    testWidgets('renders Create account button', (tester) async {
      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/register'));
      await tester.pump();

      // The header also says "Create account" — check the ElevatedButton specifically.
      expect(find.byType(ElevatedButton), findsOneWidget);
      expect(
        find.descendant(
            of: find.byType(ElevatedButton),
            matching: find.text('Create account')),
        findsOneWidget,
      );
    });

    testWidgets('shows validation error when username is too short',
        (tester) async {
      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/register'));
      await tester.pump();

      await tester.enterText(find.byType(TextFormField).first, 'ab');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      expect(find.text('Username must be at least 3 characters'), findsOneWidget);
    });

    testWidgets('shows validation error when passwords do not match',
        (tester) async {
      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/register'));
      await tester.pump();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'validuser');
      await tester.enterText(fields.at(1), 'test@example.com');
      await tester.enterText(fields.at(2), 'password123');
      await tester.enterText(fields.at(3), 'differentpassword');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('calls signUp with correct credentials', (tester) async {
      when(mockAuthService.signUp(any, any, any)).thenAnswer((_) async => _user);
      when(mockAuthService.isUsernameTaken(any)).thenAnswer((_) async => false);

      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/register'));
      await tester.pump();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'validuser');
      await tester.enterText(fields.at(1), 'test@example.com');
      await tester.enterText(fields.at(2), 'password123');
      await tester.enterText(fields.at(3), 'password123');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      await tester.pump();

      verify(mockAuthService.signUp('test@example.com', 'password123', 'validuser'))
          .called(1);
    });

    testWidgets('shows loading indicator while registering', (tester) async {
      when(mockAuthService.signUp(any, any, any))
          .thenAnswer((_) => Completer<AppUser>().future);
      when(mockAuthService.isUsernameTaken(any)).thenAnswer((_) async => false);

      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/register'));
      await tester.pump();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'validuser');
      await tester.enterText(fields.at(1), 'test@example.com');
      await tester.enterText(fields.at(2), 'password123');
      await tester.enterText(fields.at(3), 'password123');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      // Button label replaced by spinner — no "Create account" text inside the button.
      expect(
        find.descendant(
            of: find.byType(ElevatedButton),
            matching: find.text('Create account')),
        findsNothing,
      );
    });
  });

  // -------------------------------------------------------------------------
  // VerifyEmailScreen
  // -------------------------------------------------------------------------

  group('VerifyEmailScreen', () {
    testWidgets('renders title and action buttons', (tester) async {
      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/verify-email'));
      await tester.pump();

      expect(find.text('Verify your email'), findsOneWidget);
      expect(find.text("I've verified my email"), findsOneWidget);
      expect(find.text('Resend verification email'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
    });

    testWidgets('shows fallback text when no email is available', (tester) async {
      // currentUserEmail already stubbed to null in setUp
      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/verify-email'));
      await tester.pump();

      expect(find.text('your email address'), findsOneWidget);
    });

    testWidgets('shows actual email when service returns one', (tester) async {
      when(mockAuthService.currentUserEmail).thenReturn('player@example.com');

      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/verify-email'));
      await tester.pump();

      expect(find.text('player@example.com'), findsOneWidget);
      expect(find.text('your email address'), findsNothing);
    });

    testWidgets('tapping I\'ve verified calls reloadForVerification',
        (tester) async {
      when(mockAuthService.reloadAndCheckVerified())
          .thenAnswer((_) async => false);

      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/verify-email'));
      await tester.pump();

      await tester.tap(find.text("I've verified my email"));
      await tester.pumpAndSettle();

      verify(mockAuthService.reloadAndCheckVerified()).called(1);
    });

    testWidgets('shows snackbar when email is not yet verified', (tester) async {
      when(mockAuthService.reloadAndCheckVerified())
          .thenAnswer((_) async => false);

      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/verify-email'));
      await tester.pump();

      await tester.tap(find.text("I've verified my email"));
      await tester.pumpAndSettle();

      expect(find.text('Email not verified yet. Check your inbox and tap the link.'),
          findsOneWidget);
    });

    testWidgets('tapping Resend calls sendEmailVerification', (tester) async {
      when(mockAuthService.sendEmailVerification()).thenAnswer((_) async {});

      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/verify-email'));
      await tester.pump();

      await tester.tap(find.text('Resend verification email'));
      await tester.pumpAndSettle();

      verify(mockAuthService.sendEmailVerification()).called(1);
    });

    testWidgets('resend button shows cooldown after sending', (tester) async {
      when(mockAuthService.sendEmailVerification()).thenAnswer((_) async {});

      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/verify-email'));
      await tester.pump();

      await tester.tap(find.text('Resend verification email'));
      await tester.pump();
      await tester.pump();

      // Button should now show a countdown and be disabled.
      expect(find.textContaining('Resend in'), findsOneWidget);
    });

    testWidgets('tapping Sign out calls signOut', (tester) async {
      when(mockAuthService.signOut()).thenAnswer((_) async {});
      when(mockAuthService.authStateChanges)
          .thenAnswer((_) => const Stream.empty());

      await tester.pumpWidget(
          _buildApp(mockAuthService: mockAuthService, initialRoute: '/verify-email'));
      await tester.pump();

      await tester.tap(find.text('Sign out'));
      await tester.pump();

      verify(mockAuthService.signOut()).called(1);
    });
  });
}

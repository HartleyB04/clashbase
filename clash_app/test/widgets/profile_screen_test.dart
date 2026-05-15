import 'package:clash_app/models/app_user.dart';
import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/screens/profile/profile_screen.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import '../state/auth_state_test.mocks.dart';
import '../state/base_state_test.mocks.dart';

// ---------------------------------------------------------------------------
// Shared test data
// ---------------------------------------------------------------------------

final _ownUser = AppUser(
  uid: 'own-uid',
  username: 'hartley',
  displayName: 'Hartley',
  totalUpvotes: 0,
  baseCount: 0,
  createdAt: DateTime(2024),
);

final _otherUser = AppUser(
  uid: 'other-uid',
  username: 'clashpro',
  displayName: 'ClashPro',
  totalUpvotes: 0,
  baseCount: 0,
  createdAt: DateTime(2024),
);

Base _makeBase(String id, {int upvoteCount = 5}) => Base(
      baseId: id,
      authorId: 'own-uid',
      authorName: 'Hartley',
      title: 'Base $id',
      description: 'desc',
      townHallLevel: 15,
      villageType: VillageType.home,
      baseType: BaseType.war,
      imageUrl: '',
      copyLink: 'https://link.clashofclans.com/en/?action=OpenLayout&id=test',
      upvoteCount: upvoteCount,
      saveCount: 0,
      tags: [],
      createdAt: DateTime(2024, 1, 1),
      updatedAt: DateTime(2024, 1, 1),
    );

// ---------------------------------------------------------------------------
// Helper
// ---------------------------------------------------------------------------

Future<Widget> _buildApp({
  required MockBaseService mockBaseService,
  required MockAuthService mockAuthService,
  required AppUser signedInUser,
  String? viewUid,
}) async {
  when(mockAuthService.signIn(any, any)).thenAnswer((_) async => signedInUser);
  final authState = AuthState(authService: mockAuthService);
  await authState.signIn('t@t.com', 'pass');

  final baseState = BaseState(baseService: mockBaseService);

  final router = GoRouter(
    initialLocation: viewUid == null ? '/profile' : '/user/$viewUid',
    routes: [
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      GoRoute(
        path: '/user/:uid',
        builder: (_, state) =>
            ProfileScreen(viewUid: state.pathParameters['uid']),
      ),
      GoRoute(path: '/base/:id', builder: (_, _) => const Scaffold(body: Text('Detail'))),
      GoRoute(path: '/submit', builder: (_, _) => const Scaffold(body: Text('Submit'))),
    ],
  );

  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: authState),
      ChangeNotifierProvider.value(value: baseState),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

// ProfileScreen has two sequential async steps in _load():
//   1. fetch user (sync for own profile, one microtask for public)
//   2. loadUserBases (one microtask for the service call)
// Using explicit pump() calls avoids pumpAndSettle timing out on the
// CircularProgressIndicator that appears between those two steps.

/// Pumps enough frames for own-profile _load() to complete.
/// Own profile: user is already in AuthState (sync) → loadUserBases async.
Future<void> _pumpOwn(WidgetTester tester) async {
  await tester.pump(); // addPostFrameCallback → _load() starts, user fetched (sync), loadUserBases starts
  await tester.pump(); // fetchBasesByAuthor Future resolves
  await tester.pump(); // rebuild with bases
}

/// Pumps enough frames for public-profile _load() to complete.
/// Public profile: fetchUser is async → then loadUserBases async.
Future<void> _pumpPublic(WidgetTester tester) async {
  await tester.pump(); // addPostFrameCallback → _load() starts, fetchUser Future starts
  await tester.pump(); // fetchUser resolves, loadUserBases starts
  await tester.pump(); // fetchBasesByAuthor resolves
  await tester.pump(); // rebuild with bases
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  late MockBaseService mockBaseService;
  late MockAuthService mockAuthService;

  setUp(() {
    mockBaseService = MockBaseService();
    mockAuthService = MockAuthService();

    when(mockBaseService.basesStream()).thenAnswer((_) => const Stream.empty());
    when(mockBaseService.getUpvotedBaseIds(any)).thenAnswer((_) async => {});
    when(mockBaseService.getSavedBaseIds(any)).thenAnswer((_) async => {});
    when(mockAuthService.authStateChanges)
        .thenAnswer((_) => const Stream.empty());
    when(mockBaseService.fetchBasesByAuthor(any)).thenAnswer((_) async => []);
  });

  group('ProfileScreen — own profile', () {
    testWidgets('shows display name', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
      ));
      await _pumpOwn(tester);

      expect(find.text('Hartley'), findsWidgets);
    });

    testWidgets('shows @username', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
      ));
      await _pumpOwn(tester);

      expect(find.text('@hartley'), findsOneWidget);
    });

    testWidgets('app bar title is "Profile"', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
      ));
      await _pumpOwn(tester);

      expect(
        find.descendant(
            of: find.byType(AppBar), matching: find.text('Profile')),
        findsOneWidget,
      );
    });

    testWidgets('shows sign-out button', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
      ));
      await _pumpOwn(tester);

      expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
    });

    testWidgets('shows empty state when user has no bases', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
      ));
      await _pumpOwn(tester);

      expect(find.textContaining("haven't submitted"), findsOneWidget);
    });

    testWidgets('shows "Submit a base" CTA in own empty state', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
      ));
      await _pumpOwn(tester);

      expect(find.text('Submit a base'), findsOneWidget);
    });

    testWidgets('shows "My Bases" header and base titles when user has bases',
        (tester) async {
      when(mockBaseService.fetchBasesByAuthor('own-uid')).thenAnswer(
        (_) async => [_makeBase('base-1'), _makeBase('base-2')],
      );

      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
      ));
      await _pumpOwn(tester);

      expect(find.text('My Bases'), findsOneWidget);
      // Only first card is guaranteed visible in the test viewport (lazy SliverList).
      expect(find.text('Base base-1'), findsOneWidget);
    });

    testWidgets('stats are computed from loaded bases', (tester) async {
      when(mockBaseService.fetchBasesByAuthor('own-uid')).thenAnswer(
        (_) async => [
          _makeBase('x', upvoteCount: 10),
          _makeBase('y', upvoteCount: 7),
        ],
      );

      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
      ));
      await _pumpOwn(tester);

      // baseCount = 2 bases, totalUpvotes = 17
      expect(find.text('2'), findsWidgets); // base count chip + possibly elsewhere
      expect(find.text('17'), findsOneWidget);
    });
  });

  group('ProfileScreen — public profile', () {
    setUp(() {
      when(mockAuthService.getUser('other-uid'))
          .thenAnswer((_) async => _otherUser);
    });

    testWidgets('app bar title is "{username}\'s Profile"', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
        viewUid: 'other-uid',
      ));
      await _pumpPublic(tester);

      expect(
        find.descendant(
            of: find.byType(AppBar),
            matching: find.text("clashpro's Profile")),
        findsOneWidget,
      );
    });

    testWidgets('does not show sign-out button', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
        viewUid: 'other-uid',
      ));
      await _pumpPublic(tester);

      expect(find.byIcon(Icons.logout_rounded), findsNothing);
    });

    testWidgets('shows @username of viewed user', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
        viewUid: 'other-uid',
      ));
      await _pumpPublic(tester);

      expect(find.text('@clashpro'), findsOneWidget);
    });

    testWidgets('shows "Bases" header (not "My Bases") when user has bases',
        (tester) async {
      when(mockBaseService.fetchBasesByAuthor('other-uid')).thenAnswer(
        (_) async => [_makeBase('b1')],
      );

      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
        viewUid: 'other-uid',
      ));
      await _pumpPublic(tester);

      // 'Bases' appears in both the section header and the stat chip sublabel.
      expect(find.text('Bases'), findsWidgets);
      expect(find.text('My Bases'), findsNothing);
    });

    testWidgets('shows empty state without submit CTA', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
        viewUid: 'other-uid',
      ));
      await _pumpPublic(tester);

      expect(find.textContaining("hasn't submitted"), findsOneWidget);
      expect(find.text('Submit a base'), findsNothing);
    });

    testWidgets('shows "User not found" when fetchUser throws', (tester) async {
      when(mockAuthService.getUser('other-uid')).thenThrow(Exception('404'));

      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        signedInUser: _ownUser,
        viewUid: 'other-uid',
      ));
      await _pumpPublic(tester);

      expect(find.text('User not found.'), findsOneWidget);
    });
  });
}

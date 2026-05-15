import 'package:clash_app/models/app_user.dart';
import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/screens/base_detail/base_detail_screen.dart';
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

final _authorUser = AppUser(
  uid: 'author-uid',
  username: 'author',
  displayName: 'Author',
  totalUpvotes: 0,
  baseCount: 0,
  createdAt: DateTime(2024),
);

final _otherUser = AppUser(
  uid: 'other-uid',
  username: 'other',
  displayName: 'Other',
  totalUpvotes: 0,
  baseCount: 0,
  createdAt: DateTime(2024),
);

final _testBase = Base(
  baseId: 'base-1',
  authorId: 'author-uid',
  authorName: 'Author',
  title: 'TH15 War Base',
  description: 'Best war base ever',
  clanCastle: 'Dragon + Balloon',
  townHallLevel: 15,
  villageType: VillageType.home,
  baseType: BaseType.war,
  imageUrl: '', // empty avoids network calls in tests
  copyLink:
      'https://link.clashofclans.com/en/?action=OpenLayout&id=TH15%3AWB%3Atest',
  upvoteCount: 42,
  saveCount: 10,
  tags: ['anti-3star', 'war'],
  createdAt: DateTime(2024, 1, 1),
  updatedAt: DateTime(2024, 1, 1),
);

// ---------------------------------------------------------------------------
// Helper — wraps BaseDetailScreen in the required providers + GoRouter
// ---------------------------------------------------------------------------

Future<Widget> _buildApp({
  required MockBaseService mockBaseService,
  required MockAuthService mockAuthService,
  AppUser? currentUser,
}) async {
  AuthState authState;
  if (currentUser != null) {
    when(mockAuthService.signIn(any, any)).thenAnswer((_) async => currentUser);
    authState = AuthState(authService: mockAuthService);
    // synchronously prime the user — signIn is called in setUp
    await authState.signIn('t@t.com', 'pass');
  } else {
    authState = AuthState(authService: mockAuthService);
  }

  final baseState = BaseState(baseService: mockBaseService);

  final router = GoRouter(
    initialLocation: '/base/base-1',
    routes: [
      GoRoute(
        path: '/base/:id',
        builder: (_, state) =>
            BaseDetailScreen(baseId: state.pathParameters['id']!),
      ),
      GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('Home Screen'))),
      GoRoute(
          path: '/base/:id/edit',
          builder: (_, _) => const Scaffold(body: Text('Edit Screen'))),
      GoRoute(
          path: '/user/:uid',
          builder: (_, _) => const Scaffold(body: Text('Profile Screen'))),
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

// Finds any PopupMenuButton regardless of type parameter.
// find.byType(PopupMenuButton) looks for PopupMenuButton<dynamic> which does
// not match PopupMenuButton<_AuthorAction> due to Dart's reified generics.
final _popupMenuFinder =
    find.byWidgetPredicate((w) => w is PopupMenuButton);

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
    when(mockBaseService.fetchBase('base-1'))
        .thenAnswer((_) async => _testBase);
    when(mockBaseService.getUpvotedBaseIds(any)).thenAnswer((_) async => {});
    when(mockBaseService.getSavedBaseIds(any)).thenAnswer((_) async => {});
    when(mockAuthService.authStateChanges)
        .thenAnswer((_) => const Stream.empty());
  });

  group('BaseDetailScreen — loading state', () {
    testWidgets('shows CircularProgressIndicator before base loads',
        (tester) async {
      // Delay so we can observe the loading state.
      when(mockBaseService.fetchBase('base-1')).thenAnswer((_) async {
        await Future.delayed(const Duration(milliseconds: 200));
        return _testBase;
      });

      await tester.pumpWidget(
        await _buildApp(
          mockBaseService: mockBaseService,
          mockAuthService: mockAuthService,
          currentUser: _otherUser,
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200)); // drain the timer
    });
  });

  group('BaseDetailScreen — content', () {
    testWidgets('shows base title after loading', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _otherUser,
      ));
      await tester.pumpAndSettle();

      expect(find.text('TH15 War Base'), findsOneWidget);
    });

    testWidgets('shows description', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _otherUser,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Best war base ever'), findsOneWidget);
    });

    testWidgets('shows clan castle for home village base', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _otherUser,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Dragon + Balloon'), findsOneWidget);
    });

    testWidgets('shows Copy Link button', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _otherUser,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Copy Link'), findsOneWidget);
    });

    testWidgets('shows author name', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _otherUser,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Author'), findsOneWidget);
    });

    testWidgets('shows not-found message when base does not exist',
        (tester) async {
      when(mockBaseService.fetchBase('base-1')).thenAnswer((_) async => null);

      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _otherUser,
      ));
      await tester.pumpAndSettle();

      expect(find.text('This base no longer exists.'), findsOneWidget);
    });
  });

  group('BaseDetailScreen — author controls', () {
    testWidgets('author sees popup menu button', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _authorUser,
      ));
      await tester.pumpAndSettle();

      expect(_popupMenuFinder, findsOneWidget);
    });

    testWidgets('non-author does not see popup menu button', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _otherUser,
      ));
      await tester.pumpAndSettle();

      expect(_popupMenuFinder, findsNothing);
    });

    testWidgets('unauthenticated user does not see popup menu button',
        (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: null,
      ));
      await tester.pumpAndSettle();

      expect(_popupMenuFinder, findsNothing);
    });
  });

  group('BaseDetailScreen — delete flow', () {
    testWidgets('tapping Delete shows confirmation dialog', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _authorUser,
      ));
      await tester.pumpAndSettle();

      await tester.tap(_popupMenuFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Delete base?'), findsOneWidget);
    });

    testWidgets('confirming delete calls BaseService.deleteBase',
        (tester) async {
      when(mockBaseService.deleteBase('base-1')).thenAnswer((_) async {});

      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _authorUser,
      ));
      await tester.pumpAndSettle();

      await tester.tap(_popupMenuFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      // Tap the red Delete button in the AlertDialog
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pump(const Duration(milliseconds: 50));

      verify(mockBaseService.deleteBase('base-1')).called(1);
    });

    testWidgets('cancelling delete does not call BaseService.deleteBase',
        (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _authorUser,
      ));
      await tester.pumpAndSettle();

      await tester.tap(_popupMenuFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      verifyNever(mockBaseService.deleteBase(any));
    });
  });

  group('BaseDetailScreen — edit flow', () {
    testWidgets('tapping Edit navigates to edit screen', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _authorUser,
      ));
      await tester.pumpAndSettle();

      await tester.tap(_popupMenuFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Screen'), findsOneWidget);
    });
  });
}

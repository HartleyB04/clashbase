import 'package:clash_app/models/app_user.dart';
import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:clash_app/widgets/base_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import '../state/auth_state_test.mocks.dart';
import '../state/base_state_test.mocks.dart';

// ---------------------------------------------------------------------------
// Shared test data
// ---------------------------------------------------------------------------

final _testBase = Base(
  baseId: 'base-1',
  authorId: 'author-uid',
  authorName: 'ClashPro',
  title: 'Anti 3-Star TH15',
  description: 'Strong war base',
  townHallLevel: 15,
  villageType: VillageType.home,
  baseType: BaseType.war,
  imageUrl: '', // empty avoids network calls
  copyLink:
      'https://link.clashofclans.com/en/?action=OpenLayout&id=TH15%3AWB%3Atest',
  upvoteCount: 42,
  saveCount: 7,
  tags: [],
  createdAt: DateTime(2024, 1, 1),
  updatedAt: DateTime(2024, 1, 1),
);

final _loggedInUser = AppUser(
  uid: 'user-uid',
  username: 'tester',
  displayName: 'tester',
  totalUpvotes: 0,
  baseCount: 0,
  createdAt: DateTime(2024),
);

// ---------------------------------------------------------------------------
// Helper
// ---------------------------------------------------------------------------

Widget _buildCard({
  required MockBaseService mockBaseService,
  required MockAuthService mockAuthService,
  AppUser? currentUser,
  VoidCallback? onTap,
}) {
  AuthState authState;
  if (currentUser != null) {
    when(mockAuthService.signIn(any, any)).thenAnswer((_) async => currentUser);
    authState = AuthState(authService: mockAuthService);
    authState.signIn('t@t.com', 'pass');
  } else {
    authState = AuthState(authService: mockAuthService);
  }

  final baseState = BaseState(baseService: mockBaseService);

  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: authState),
      ChangeNotifierProvider.value(value: baseState),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: BaseCard(base: _testBase, onTap: onTap),
      ),
    ),
  );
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
  });

  group('BaseCard — content', () {
    testWidgets('shows base title', (tester) async {
      await tester.pumpWidget(_buildCard(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));

      expect(find.text('Anti 3-Star TH15'), findsOneWidget);
    });

    testWidgets('shows upvote count', (tester) async {
      await tester.pumpWidget(_buildCard(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));

      expect(find.text('42'), findsOneWidget);
    });

    testWidgets('shows save count', (tester) async {
      await tester.pumpWidget(_buildCard(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));

      expect(find.text('7'), findsOneWidget);
    });

    testWidgets('shows author name', (tester) async {
      await tester.pumpWidget(_buildCard(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));

      expect(find.textContaining('ClashPro'), findsOneWidget);
    });

    testWidgets('calls onTap when card is tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(_buildCard(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        onTap: () => tapped = true,
      ));

      await tester.tap(find.byType(InkWell).first);
      expect(tapped, true);
    });
  });

  group('BaseCard — upvote button when not logged in', () {
    testWidgets('tapping upvote does nothing when user is null', (tester) async {
      await tester.pumpWidget(_buildCard(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: null,
      ));

      await tester.tap(
        find.byIcon(Icons.arrow_upward_outlined),
        warnIfMissed: false,
      );
      await tester.pump();

      verifyNever(mockBaseService.toggleUpvote(any, any, any));
    });

    testWidgets('tapping save does nothing when user is null', (tester) async {
      await tester.pumpWidget(_buildCard(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: null,
      ));

      await tester.tap(
        find.byIcon(Icons.bookmark_outline_rounded),
        warnIfMissed: false,
      );
      await tester.pump();

      verifyNever(mockBaseService.toggleSave(any, any, any));
    });
  });

  group('BaseCard — upvote button when logged in', () {
    testWidgets('tapping upvote calls toggleUpvote', (tester) async {
      when(mockBaseService.toggleUpvote(any, any, any))
          .thenAnswer((_) async {});

      await tester.pumpWidget(_buildCard(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _loggedInUser,
      ));

      await tester.tap(find.byIcon(Icons.arrow_upward_outlined));
      await tester.pump();

      verify(mockBaseService.toggleUpvote('base-1', 'user-uid', false)).called(1);
    });

    testWidgets('tapping save calls toggleSave', (tester) async {
      when(mockBaseService.toggleSave(any, any, any)).thenAnswer((_) async {});

      await tester.pumpWidget(_buildCard(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        currentUser: _loggedInUser,
      ));

      await tester.tap(find.byIcon(Icons.bookmark_outline_rounded));
      await tester.pump();

      verify(mockBaseService.toggleSave('base-1', 'user-uid', false)).called(1);
    });

    testWidgets('upvote button shows filled icon when base is already upvoted',
        (tester) async {
      when(mockBaseService.getUpvotedBaseIds(any))
          .thenAnswer((_) async => {'base-1'});

      final baseState = BaseState(baseService: mockBaseService);
      await baseState.loadUserInteractions('user-uid');

      when(mockAuthService.signIn(any, any))
          .thenAnswer((_) async => _loggedInUser);
      final authState = AuthState(authService: mockAuthService);
      await authState.signIn('t@t.com', 'pass');

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authState),
            ChangeNotifierProvider.value(value: baseState),
          ],
          child: MaterialApp(
            home: Scaffold(body: BaseCard(base: _testBase)),
          ),
        ),
      );

      // Filled upvote icon is shown when isUpvoted == true
      expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);
    });

    testWidgets('save button shows filled icon when base is already saved',
        (tester) async {
      when(mockBaseService.getSavedBaseIds(any))
          .thenAnswer((_) async => {'base-1'});

      final baseState = BaseState(baseService: mockBaseService);
      await baseState.loadUserInteractions('user-uid');

      when(mockAuthService.signIn(any, any))
          .thenAnswer((_) async => _loggedInUser);
      final authState = AuthState(authService: mockAuthService);
      await authState.signIn('t@t.com', 'pass');

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authState),
            ChangeNotifierProvider.value(value: baseState),
          ],
          child: MaterialApp(
            home: Scaffold(body: BaseCard(base: _testBase)),
          ),
        ),
      );

      expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);
    });
  });
}

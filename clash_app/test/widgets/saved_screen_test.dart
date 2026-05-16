import 'dart:async';

import 'package:clash_app/models/app_user.dart';
import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/screens/saved/saved_screen.dart';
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

final _user = AppUser(
  uid: 'user-uid',
  username: 'hartley',
  displayName: 'Hartley',
  totalUpvotes: 0,
  baseCount: 0,
  createdAt: DateTime(2024),
);

Base _makeBase(String id) => Base(
      baseId: id,
      authorId: 'user-uid',
      authorName: 'Hartley',
      title: 'Base $id',
      description: 'desc',
      townHallLevel: 15,
      villageType: VillageType.home,
      baseType: BaseType.war,
      imageUrl: '',
      copyLink: 'https://link.clashofclans.com/en/?action=OpenLayout&id=test',
      upvoteCount: 3,
      saveCount: 1,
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
}) async {
  when(mockAuthService.signIn(any, any)).thenAnswer((_) async => _user);
  final authState = AuthState(authService: mockAuthService);
  await authState.signIn('t@t.com', 'pass');

  final baseState = BaseState(baseService: mockBaseService);

  final router = GoRouter(
    initialLocation: '/saved',
    routes: [
      GoRoute(path: '/saved', builder: (_, _) => const SavedScreen()),
      GoRoute(path: '/home', builder: (_, _) => const Scaffold(body: Text('Home'))),
      GoRoute(path: '/base/:id', builder: (_, _) => const Scaffold(body: Text('Detail'))),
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

// SavedScreen._load() calls loadSavedBases which has two sequential awaits:
//   1. getSavedBaseIds (one microtask)
//   2. Future.wait([fetchBase(...)]) (one microtask per ID)
// Plus the postFrameCallback delay before _load() starts.

/// Pumps enough frames for an empty saved list to load.
Future<void> _pumpEmpty(WidgetTester tester) async {
  await tester.pump(); // postFrameCallback → _load() → loadSavedBases starts
  await tester.pump(); // getSavedBaseIds({}) resolves, Future.wait([]) resolves
  await tester.pump(); // loading = false, rebuild
}

/// Pumps enough frames for a saved list with one base to load.
Future<void> _pumpWithBases(WidgetTester tester) async {
  await tester.pump(); // postFrameCallback → _load() → loadSavedBases starts
  await tester.pump(); // getSavedBaseIds resolves
  await tester.pump(); // fetchBase resolves
  await tester.pump(); // loading = false, rebuild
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

    when(mockAuthService.authStateChanges)
        .thenAnswer((_) => const Stream.empty());
    when(mockBaseService.basesStream()).thenAnswer((_) => const Stream.empty());
    when(mockBaseService.getUpvotedBaseIds(any)).thenAnswer((_) async => {});
    when(mockBaseService.getSavedBaseIds(any)).thenAnswer((_) async => {});
    when(mockBaseService.fetchBase(any)).thenAnswer((_) async => null);
  });

  group('SavedScreen', () {
    testWidgets('shows "Saved" app bar title', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));
      await _pumpEmpty(tester);

      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('Saved')),
        findsOneWidget,
      );
    });

    testWidgets('shows loading spinner while fetching saved bases',
        (tester) async {
      // Never-completing future keeps savedBasesLoading = true indefinitely.
      when(mockBaseService.getSavedBaseIds(any))
          .thenAnswer((_) => Completer<Set<String>>().future);

      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));

      // pump 1: postFrameCallback fires → loadSavedBases starts → savedBasesLoading = true
      // pump 2: rebuild with spinner
      await tester.pump();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows empty state when no bases are saved', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));
      await _pumpEmpty(tester);

      expect(find.text('No saved bases yet'), findsOneWidget);
    });

    testWidgets('shows "Browse bases" button in empty state', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));
      await _pumpEmpty(tester);

      expect(find.text('Browse bases'), findsOneWidget);
    });

    testWidgets('shows base card when user has a saved base', (tester) async {
      when(mockBaseService.getSavedBaseIds(any))
          .thenAnswer((_) async => {'base-1'});
      when(mockBaseService.fetchBase('base-1'))
          .thenAnswer((_) async => _makeBase('base-1'));

      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));
      await _pumpWithBases(tester);

      expect(find.text('Base base-1'), findsOneWidget);
    });

    testWidgets('swiping a base calls toggleSave to unsave it', (tester) async {
      when(mockBaseService.getSavedBaseIds(any))
          .thenAnswer((_) async => {'base-1'});
      when(mockBaseService.fetchBase('base-1'))
          .thenAnswer((_) async => _makeBase('base-1'));
      when(mockBaseService.toggleSave(any, any, any))
          .thenAnswer((_) async {});

      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));
      await _pumpWithBases(tester);

      // Swipe the Dismissible card from right to left.
      await tester.drag(
        find.byType(Dismissible).first,
        const Offset(-500, 0),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      verify(mockBaseService.toggleSave(any, any, any)).called(1);
    });
  });
}

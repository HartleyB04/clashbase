import 'package:clash_app/models/app_user.dart';
import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/screens/submit_base/submit_base_screen.dart';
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

final _currentUser = AppUser(
  uid: 'user-uid',
  username: 'testuser',
  displayName: 'testuser',
  totalUpvotes: 0,
  baseCount: 0,
  createdAt: DateTime(2024),
);

final _existingBase = Base(
  baseId: 'base-1',
  authorId: 'user-uid',
  authorName: 'testuser',
  title: 'Existing Base Title',
  description: 'Existing description',
  clanCastle: 'Dragon',
  townHallLevel: 15,
  villageType: VillageType.home,
  baseType: BaseType.war,
  imageUrl: '', // empty avoids network calls
  copyLink:
      'https://link.clashofclans.com/en/?action=OpenLayout&id=TH15%3AWB%3Atest',
  upvoteCount: 0,
  saveCount: 0,
  tags: ['anti-3star'],
  createdAt: DateTime(2024, 1, 1),
  updatedAt: DateTime(2024, 1, 1),
);

// ---------------------------------------------------------------------------
// Helper
// ---------------------------------------------------------------------------

Future<Widget> _buildApp({
  required MockBaseService mockBaseService,
  required MockAuthService mockAuthService,
  Base? existingBase,
}) async {
  when(mockAuthService.signIn(any, any)).thenAnswer((_) async => _currentUser);
  final authState = AuthState(authService: mockAuthService);
  await authState.signIn('t@t.com', 'pass');

  final baseState = BaseState(baseService: mockBaseService);

  final router = GoRouter(
    initialLocation: '/submit',
    routes: [
      GoRoute(
        path: '/submit',
        builder: (_, _) => SubmitBaseScreen(existingBase: existingBase),
      ),
      GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('Home'))),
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

  group('SubmitBaseScreen — create mode', () {
    testWidgets('app bar title is "Submit base"', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));
      await tester.pump();

      expect(
        find.descendant(
            of: find.byType(AppBar), matching: find.text('Submit base')),
        findsOneWidget,
      );
    });

    testWidgets('app bar title is "Edit base"', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        existingBase: _existingBase,
      ));
      await tester.pump();

      expect(
        find.descendant(
            of: find.byType(AppBar), matching: find.text('Edit base')),
        findsOneWidget,
      );
    });

    testWidgets('title field starts empty', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));
      await tester.pump();

      final titleField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Base title'),
      );
      expect(titleField.controller?.text, isEmpty);
    });

    testWidgets('link field starts empty', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));
      await tester.pump();

      final linkField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Base link'),
      );
      expect(linkField.controller?.text, isEmpty);
    });

    testWidgets('link field is editable in create mode', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
      ));
      await tester.pump();

      final linkTextField = tester.widget<TextField>(
        find.descendant(
          of: find.widgetWithText(TextFormField, 'Base link'),
          matching: find.byType(TextField),
        ),
      );
      expect(linkTextField.readOnly, false);
    });
  });

  group('SubmitBaseScreen — edit mode', () {
    testWidgets('app bar title is "Edit base"', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        existingBase: _existingBase,
      ));
      await tester.pump();

      expect(find.text('Edit base'), findsOneWidget);
    });

    testWidgets('submit button label is "Update base"', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        existingBase: _existingBase,
      ));
      await tester.pump();

      expect(find.widgetWithText(ElevatedButton, 'Update base'), findsOneWidget);
    });

    testWidgets('title field is pre-filled with existing base title',
        (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        existingBase: _existingBase,
      ));
      await tester.pump();

      expect(find.text('Existing Base Title'), findsOneWidget);
    });

    testWidgets('link field is pre-filled with existing copyLink',
        (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        existingBase: _existingBase,
      ));
      await tester.pump();

      final linkField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Base link'),
      );
      expect(linkField.controller?.text, _existingBase.copyLink);
    });

    testWidgets('link field is read-only in edit mode', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        existingBase: _existingBase,
      ));
      await tester.pump();

      final linkTextField = tester.widget<TextField>(
        find.descendant(
          of: find.widgetWithText(TextFormField, 'Base link'),
          matching: find.byType(TextField),
        ),
      );
      expect(linkTextField.readOnly, true);
    });

    testWidgets('TH level indicator is visible from pre-filled link',
        (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        existingBase: _existingBase,
      ));
      await tester.pump();

      // The TH indicator shows the detected level from the existing base
      expect(find.textContaining('TH15'), findsAtLeastNWidgets(1));
    });

    testWidgets('description field is pre-filled', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        existingBase: _existingBase,
      ));
      await tester.pump();

      expect(find.text('Existing description'), findsOneWidget);
    });

    testWidgets('pre-filled tag is shown as chip', (tester) async {
      await tester.pumpWidget(await _buildApp(
        mockBaseService: mockBaseService,
        mockAuthService: mockAuthService,
        existingBase: _existingBase,
      ));
      await tester.pump();

      // Tags are rendered as Chip widgets; 'anti-3star' should be present
      expect(find.text('anti-3star'), findsOneWidget);
    });
  });
}

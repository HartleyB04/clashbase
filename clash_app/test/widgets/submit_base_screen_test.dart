import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/screens/submit_base/submit_base_screen.dart';
import 'package:clash_app/services/auth_service.dart';
import 'package:clash_app/services/base_service.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'submit_base_screen_test.mocks.dart';

@GenerateMocks([BaseService, AuthService])
void main() {
  late MockBaseService mockBaseService;
  late MockAuthService mockAuthService;

  final existingBase = Base(
    baseId: 'base-1',
    authorId: 'author-1',
    authorName: 'ClashKing',
    title: 'Existing War Base',
    description: 'A great base',
    townHallLevel: 15,
    villageType: VillageType.home,
    baseType: BaseType.war,
    imageUrl: 'https://example.com/image.jpg',
    copyLink:
        'https://link.clashofclans.com/en/?action=OpenLayout&id=TH15%3AWB%3Atest',
    upvoteCount: 0,
    saveCount: 0,
    tags: ['anti-3star'],
    createdAt: DateTime(2024),
    updatedAt: DateTime(2024),
  );

  setUp(() {
    mockBaseService = MockBaseService();
    mockAuthService = MockAuthService();
    when(mockBaseService.basesStream()).thenAnswer((_) => const Stream.empty());
    when(mockAuthService.authStateChanges)
        .thenAnswer((_) => const Stream.empty());
  });

  Widget buildSubject({Base? existingBase}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthState(authService: mockAuthService),
        ),
        ChangeNotifierProvider(
          create: (_) => BaseState(baseService: mockBaseService),
        ),
      ],
      child: MaterialApp(
        home: SubmitBaseScreen(existingBase: existingBase),
      ),
    );
  }

  group('Create mode', () {
    testWidgets('shows Submit base title in app bar', (tester) async {
      await tester.pumpWidget(buildSubject());
      expect(find.text('Submit base'), findsOneWidget);
    });

    testWidgets('shows Submit base button', (tester) async {
      await tester.pumpWidget(buildSubject());
      expect(find.text('Submit base'), findsWidgets);
    });

    testWidgets('shows validation errors when submitting empty form',
        (tester) async {
      await tester.pumpWidget(buildSubject());

      // Tap submit without filling anything.
      await tester.tap(find.text('Submit base').last);
      await tester.pumpAndSettle();

      expect(find.text('Base link is required'), findsOneWidget);
      expect(find.text('Title is required'), findsOneWidget);
    });

    testWidgets('shows error for invalid CoC link', (tester) async {
      await tester.pumpWidget(buildSubject());

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'https://google.com',
      );
      await tester.tap(find.text('Submit base').last);
      await tester.pumpAndSettle();

      expect(
        find.text('Must be a valid Clash of Clans base link'),
        findsOneWidget,
      );
    });

    testWidgets('TH indicator appears when valid link is entered',
        (tester) async {
      await tester.pumpWidget(buildSubject());

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'https://link.clashofclans.com/en/?action=OpenLayout&id=TH15%3AWB%3Atest',
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('TH15'), findsOneWidget);
    });
  });

  group('Edit mode', () {
    testWidgets('shows Edit base title in app bar', (tester) async {
      await tester.pumpWidget(buildSubject(existingBase: existingBase));
      expect(find.text('Edit base'), findsOneWidget);
    });

    testWidgets('pre-fills title field', (tester) async {
      await tester.pumpWidget(buildSubject(existingBase: existingBase));

      final titleField = find.byType(TextFormField).at(1);
      expect(
        tester.widget<TextFormField>(titleField).controller?.text,
        'Existing War Base',
      );
    });

    testWidgets('shows Save changes button', (tester) async {
      await tester.pumpWidget(buildSubject(existingBase: existingBase));
      expect(find.text('Save changes'), findsOneWidget);
    });

    testWidgets('link field is read-only in edit mode', (tester) async {
      await tester.pumpWidget(buildSubject(existingBase: existingBase));

      expect(
        find.text('Base link (cannot be changed)'),
        findsOneWidget,
      );
    });

    testWidgets('pre-fills tags', (tester) async {
      await tester.pumpWidget(buildSubject(existingBase: existingBase));
      expect(find.text('anti-3star'), findsOneWidget);
    });
  });
}
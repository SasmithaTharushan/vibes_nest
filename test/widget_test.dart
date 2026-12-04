import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vibes_nest/main.dart';
import 'package:vibes_nest/pages/breath_control_page.dart';
import 'package:vibes_nest/pages/stay_calm_page.dart';
import 'package:vibes_nest/services/app_services.dart';
import 'package:vibes_nest/services/auth_service.dart';
import 'package:vibes_nest/services/companion_ai.dart';

Widget _wrap(Widget child) => MaterialApp(home: child);

Widget _app(MockFirebaseAuth auth) => AppServices(
      authService: AuthService(auth, FakeFirebaseFirestore()),
      companionAi: const OfflineCompanion(),
      child: const VibesNestApp(),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('First launch shows a skippable introduction', (tester) async {
    await tester.pumpWidget(_app(MockFirebaseAuth()));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.text('Step 2 of 3'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('Signed-out users see the welcome screen', (tester) async {
    SharedPreferences.setMockInitialValues({'intro_seen': true});
    await tester.pumpWidget(_app(MockFirebaseAuth()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Welcome to Vibes Nest', findRichText: true),
        findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
  });

  testWidgets('Signed-in users go straight to Home, greeted by name',
      (tester) async {
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'sas@example.com', displayName: 'Sasmitha'),
    );
    await tester.pumpWidget(_app(auth));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sasmitha'), findsOneWidget);
    expect(find.text('Vibes Nest'), findsOneWidget);
    expect(find.byTooltip('Your profile'), findsOneWidget);
    expect(find.byTooltip('Your garden'), findsOneWidget);
  });

  testWidgets('Stay Calm walks through all five grounding steps',
      (tester) async {
    await tester.pumpWidget(_wrap(const StayCalmPage()));
    expect(find.text('Name 5 things you can SEE'), findsOneWidget);

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Next'));
      await tester.pump();
    }
    expect(find.text('Name 1 thing you can TASTE'), findsOneWidget);

    await tester.tap(find.text('Finish'));
    await tester.pump();
    expect(find.text('Well done.'), findsOneWidget);
  });

  testWidgets('Breath Control starts and stops', (tester) async {
    await tester.pumpWidget(_wrap(const BreathControlPage()));
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.text('Breathe in'), findsOneWidget);

    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(find.text('Start'), findsOneWidget);
  });
}

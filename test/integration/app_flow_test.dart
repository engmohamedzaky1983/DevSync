import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:dev_sync/main.dart';
import '../test_helper.dart';

void main() {
  setupMockFirebase();

  setUpAll(() async {
    await Firebase.initializeApp();
  });

  testWidgets('App Flow Integration Test: Launches DevSyncApp with providers and renders IntroScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const DevSyncApp());
    await tester.pump(const Duration(milliseconds: 1200));

    expect(find.text('DevSync'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Sign in with Email'), findsOneWidget);
  });
}

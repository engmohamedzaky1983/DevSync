import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:dev_sync/screens/messages_screen.dart';
import '../test_helper.dart';

void main() {
  setupMockFirebase();

  setUpAll(() async {
    await Firebase.initializeApp();
  });

  Widget createWidgetUnderTest() {
    return const MaterialApp(
      home: MessagesScreen(),
    );
  }

  testWidgets('MessagesScreen renders header title and tab filter pills',
      (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pump(const Duration(milliseconds: 500));

    // Verify header title
    expect(find.text('Messages & Requests'), findsOneWidget);

    // Verify filter pills
    expect(find.text('Received'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
  });
}

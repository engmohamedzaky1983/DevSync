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

    // Verify filter pills and tab order: Sent appears before Received
    final sentFinder = find.text('Sent');
    final receivedFinder = find.text('Received');
    expect(sentFinder, findsOneWidget);
    expect(receivedFinder, findsOneWidget);

    final sentX = tester.getTopLeft(sentFinder).dx;
    final receivedX = tester.getTopLeft(receivedFinder).dx;
    expect(sentX, lessThan(receivedX));
  });
}

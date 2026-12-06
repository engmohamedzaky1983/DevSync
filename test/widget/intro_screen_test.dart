import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:dev_sync/screens/intro_screen.dart';
import 'package:dev_sync/cubits/auth_cubit.dart';
import '../test_helper.dart';

void main() {
  setupMockFirebase();

  setUpAll(() async {
    await Firebase.initializeApp();
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      home: BlocProvider<AuthCubit>(
        create: (_) => AuthCubit(),
        child: const IntroScreen(),
      ),
    );
  }

  testWidgets('IntroScreen renders title, subtitle, and login buttons',
      (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pump(const Duration(milliseconds: 1200));

    // Verify main text elements
    expect(find.text('DevSync'), findsOneWidget);
    expect(find.text('Secure AI Project Collaborator'), findsOneWidget);

    // Verify buttons
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Sign in with Email'), findsOneWidget);
  });
}

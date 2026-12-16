import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mindmender_mobile/main.dart';

void main() {
  testWidgets('shows the MindMender sign-in screen when logged out', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: AuthPage(onSignedIn: (_) {})));
    await tester.pump();

    expect(find.text('Welcome back.'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('New here? Create an account'), findsOneWidget);
  });
}

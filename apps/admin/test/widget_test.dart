import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/landingpage.dart';

void main() {
  testWidgets('Admin sign-in validates an empty password', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AdminLandingPage()));
    final password = find.byType(TextField);
    expect(password, findsOneWidget);
    expect(tester.widget<TextField>(password).obscureText, isTrue);
    await tester.tap(find.text('Sign In'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Please enter your password.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

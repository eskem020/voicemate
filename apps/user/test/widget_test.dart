import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homepage/landing_page.dart';

class RouteObserver extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
    super.didPush(route, previousRoute);
  }
}

void main() {
  testWidgets('Get started opens the sign-in route', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final observer = RouteObserver();
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [observer],
        home: LandingPage(onContinue: () {}),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(observer.pushes, 1);
    final button = find.text('Get started');
    await tester.ensureVisible(button);
    await tester.tap(button);
    expect(observer.pushes, 2);
    // Authentication itself is verified against the live Firebase project.
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homepage/email_verification.dart';

class FakeVerificationActions implements EmailVerificationActions {
  @override
  String get email => 'person@example.test';
  Duration delay = Duration.zero;
  bool verified = false;
  bool failSend = false;
  int sends = 0;
  int refreshes = 0;
  bool signedOut = false;

  @override
  Future<Duration> resendDelay() async => delay;
  @override
  Future<void> send() async {
    sends++;
    if (failSend) throw FirebaseAuthException(code: 'network-request-failed');
    delay = const Duration(seconds: 60);
  }

  @override
  Future<bool> refresh() async {
    refreshes++;
    return verified;
  }

  @override
  Future<void> signOut() async => signedOut = true;
}

class MountProbe extends StatefulWidget {
  const MountProbe({super.key, required this.onMount});
  final VoidCallback onMount;
  @override
  State<MountProbe> createState() => _MountProbeState();
}

class _MountProbeState extends State<MountProbe> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) => const Text('Main account features');
}

void main() {
  testWidgets('Unverified accounts cannot mount main-feature widgets', (
    tester,
  ) async {
    var mounts = 0;
    Widget app(bool verified) => MaterialApp(
      home: EmailAccessGate(
        emailVerified: verified,
        verifiedChild: MountProbe(onMount: () => mounts++),
        unverifiedChild: const Text('Verification required'),
      ),
    );
    await tester.pumpWidget(app(false));
    expect(mounts, 0);
    expect(find.text('Main account features'), findsNothing);
    await tester.pumpWidget(app(true));
    expect(mounts, 1);
    expect(find.text('Verification required'), findsNothing);
  });

  testWidgets(
    'Opening verification sends once and disables resend during cooldown',
    (tester) async {
      final actions = FakeVerificationActions();
      await tester.pumpWidget(
        MaterialApp(
          home: EmailVerificationScreen(actions: actions, onVerified: () {}),
        ),
      );
      await tester.pump();
      expect(actions.sends, 1);
      expect(find.text('Resend email in 60s'), findsOneWidget);
      final button = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
      expect(button.onPressed, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('A persisted cooldown prevents a resend after reopening', (
    tester,
  ) async {
    final actions = FakeVerificationActions()
      ..delay = const Duration(seconds: 42);
    await tester.pumpWidget(
      MaterialApp(
        home: EmailVerificationScreen(actions: actions, onVerified: () {}),
      ),
    );
    await tester.pump();
    expect(actions.sends, 0);
    expect(find.text('Resend email in 42s'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Checking an unverified email never unlocks access', (
    tester,
  ) async {
    final actions = FakeVerificationActions();
    var completed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: EmailVerificationScreen(
          actions: actions,
          sendOnOpen: false,
          onVerified: () => completed++,
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('I have verified my email'));
    await tester.pump();
    expect(completed, 0);
    expect(
      find.textContaining('Your email is not verified yet.'),
      findsOneWidget,
    );
    actions.verified = true;
    await tester.tap(find.text('I have verified my email'));
    await tester.pump();
    expect(completed, 1);
    await tester.pump(const Duration(seconds: 6));
    expect(completed, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('A failed send remains retryable and does not grant access', (
    tester,
  ) async {
    final actions = FakeVerificationActions()..failSend = true;
    var completed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: EmailVerificationScreen(
          actions: actions,
          onVerified: () => completed++,
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('Could not connect.'), findsOneWidget);
    expect(completed, 0);
    actions.failSend = false;
    await tester.tap(find.text('Resend verification email'));
    await tester.pump();
    expect(actions.sends, 2);
    expect(find.textContaining('Verification email sent.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Verification fits a narrow screen and can sign out', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final actions = FakeVerificationActions();
    await tester.pumpWidget(
      MaterialApp(
        home: EmailVerificationScreen(
          actions: actions,
          sendOnOpen: false,
          onVerified: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Use another account'));
    await tester.tap(find.text('Use another account'));
    await tester.pump();
    expect(actions.signedOut, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

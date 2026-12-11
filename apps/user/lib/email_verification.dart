import 'audit_service.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The auth provider is the source of truth; no editable profile flag grants access.
class EmailAccessGate extends StatelessWidget {
  const EmailAccessGate({
    super.key,
    required this.emailVerified,
    required this.verifiedChild,
    required this.unverifiedChild,
  });

  final bool emailVerified;
  final Widget verifiedChild;
  final Widget unverifiedChild;

  @override
  Widget build(BuildContext context) =>
      emailVerified ? verifiedChild : unverifiedChild;
}

abstract class EmailVerificationActions {
  String get email;
  Future<Duration> resendDelay();
  Future<void> send();
  Future<bool> refresh();
  Future<void> signOut();
}

class FirebaseEmailVerificationActions implements EmailVerificationActions {
  FirebaseEmailVerificationActions(this.auth);

  final FirebaseAuth auth;
  static const resendInterval = Duration(seconds: 60);
  static const returnUrl = 'https://voicemate-it415.vercel.app/';

  User get _user {
    final user = auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(code: 'user-token-expired');
    }
    return user;
  }

  String get _sentKey => 'verification_email_sent_${_user.uid}';

  @override
  String get email => auth.currentUser?.email ?? '';

  @override
  Future<Duration> resendDelay() async {
    final prefs = await SharedPreferences.getInstance();
    final sent = prefs.getInt(_sentKey);
    if (sent == null) return Duration.zero;
    final remaining =
        resendInterval -
        DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(sent));
    // A changed device clock must not create a cooldown longer than one minute.
    if (remaining > resendInterval) return resendInterval;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  @override
  Future<void> send() async {
    if (await resendDelay() > Duration.zero) return;
    final user = _user;
    if (user.emailVerified) return;
    await auth.setLanguageCode('en');
    await user.sendEmailVerification(ActionCodeSettings(url: returnUrl));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_sentKey, DateTime.now().millisecondsSinceEpoch);
    await AuditService.tryRecord(action: 'email_verification_sent');
  }

  @override
  Future<bool> refresh() async {
    final uid = _user.uid;
    final wasVerified = _user.emailVerified;
    await _user.reload();
    final fresh = auth.currentUser;
    if (fresh == null || fresh.uid != uid || !fresh.emailVerified) return false;
    // Firestore must see the new email_verified claim, not the pre-verification token.
    await fresh.getIdToken(true);
    if (!wasVerified) await AuditService.tryRecord(action: 'email_verified');
    return true;
  }

  @override
  Future<void> signOut() async {
    await AuditService.tryRecord(action: 'logout', status: 'info');
    await auth.signOut();
  }
}

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({
    super.key,
    required this.actions,
    required this.onVerified,
    this.sendOnOpen = true,
  });

  final EmailVerificationActions actions;
  final VoidCallback onVerified;
  final bool sendOnOpen;

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _sending = false;
  bool _checking = false;
  bool _signingOut = false;
  bool _completed = false;
  int _cooldown = 0;
  int _ticks = 0;
  String? _message;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_initialize());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _completed || _signingOut) return;
      if (_cooldown > 0) setState(() => _cooldown--);
      _ticks++;
      if (_ticks % 5 == 0 &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        unawaited(_check(manual: false));
      }
    });
  }

  Future<void> _initialize() async {
    try {
      final delay = await widget.actions.resendDelay();
      if (!mounted) return;
      setState(() => _cooldown = (delay.inMilliseconds / 1000).ceil());
      if (widget.sendOnOpen && _cooldown == 0) await _send();
    } catch (error) {
      _showError(error);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_check(manual: false));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _showError(Object error) {
    if (!mounted) return;
    var message =
        'Could not connect. Check your internet connection and try again.';
    if (error is FirebaseAuthException) {
      message = switch (error.code) {
        'too-many-requests' =>
          'Too many requests. Please wait before trying again.',
        'user-token-expired' || 'user-disabled' || 'user-not-found' =>
          'Your session has ended. Sign out and sign in again.',
        'unauthorized-continue-uri' || 'invalid-continue-uri' =>
          'The verification link is not configured correctly. Contact the project administrator.',
        _ => message,
      };
    }
    setState(() {
      _message = message;
      _error = true;
    });
  }

  Future<void> _send() async {
    if (_sending || _signingOut || _completed || _cooldown > 0) return;
    setState(() => _sending = true);
    try {
      await widget.actions.send();
      final delay = await widget.actions.resendDelay();
      if (!mounted) return;
      setState(() {
        _cooldown = (delay.inMilliseconds / 1000).ceil();
        _message = 'Verification email sent. Check your inbox and spam folder.';
        _error = false;
      });
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _check({required bool manual}) async {
    if (_checking || _signingOut || _completed) return;
    setState(() => _checking = true);
    try {
      final verified = await widget.actions.refresh();
      if (!mounted) return;
      if (verified) {
        _completed = true;
        _timer?.cancel();
        widget.onVerified();
      } else if (manual) {
        setState(() {
          _message =
              'Your email is not verified yet. Open the link in your email, then check again.';
          _error = true;
        });
      }
    } catch (error) {
      if (manual) _showError(error);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      await widget.actions.signOut();
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF0077B6);
    const ink = Color(0xFF0D2B4E);
    return Scaffold(
      backgroundColor: const Color(0xFFEAF4FB),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: Color(0xFFB8D4E8)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/images/appicon.png',
                        width: 76,
                        height: 76,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Verify your email',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Open the VoiceMate verification link sent to:',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        widget.actions.email,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: blue,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Verify your email before using Translate, Training and the other account features.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF527089), height: 1.5),
                      ),
                      if (_message != null) ...[
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _error
                                ? const Color(0xFFFFF1F0)
                                : const Color(0xFFEAF8F0),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _message!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _error
                                  ? const Color(0xFFA32828)
                                  : const Color(0xFF176644),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: blue,
                            padding: const EdgeInsets.all(16),
                          ),
                          onPressed: _checking || _signingOut || _completed
                              ? null
                              : () => _check(manual: true),
                          icon: _checking
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.mark_email_read_outlined),
                          label: Text(
                            _checking
                                ? 'Checking...'
                                : 'I have verified my email',
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed:
                              _sending ||
                                  _signingOut ||
                                  _completed ||
                                  _cooldown > 0
                              ? null
                              : _send,
                          child: Text(
                            _sending
                                ? 'Sending...'
                                : _cooldown > 0
                                ? 'Resend email in ${_cooldown}s'
                                : 'Resend verification email',
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _signingOut || _completed ? null : _signOut,
                        child: Text(
                          _signingOut
                              ? 'Signing out...'
                              : 'Use another account',
                        ),
                      ),
                      const Text(
                        'If a link has expired or was already used, request a new email.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF527089),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Creates a profile only after verification and a refreshed ID token.
class VerifiedProfileGate extends StatefulWidget {
  const VerifiedProfileGate({
    super.key,
    required this.user,
    required this.child,
  });
  final User user;
  final Widget child;

  @override
  State<VerifiedProfileGate> createState() => _VerifiedProfileGateState();
}

class _VerifiedProfileGateState extends State<VerifiedProfileGate> {
  late Future<void> _ready = _prepare();

  Future<void> _prepare() async {
    await widget.user.getIdToken(true);
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.user.uid);
    final email = widget.user.email ?? '';
    final name = widget.user.displayName?.trim();
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (snapshot.exists) return;
      transaction.set(ref, {
        'name': name != null && name.isNotEmpty ? name : email.split('@').first,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
        'sessionCount': 0,
        'trainingProgress': 0.0,
        'trainedHours': 0.0,
      });
    });
  }

  @override
  void didUpdateWidget(covariant VerifiedProfileGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.uid != widget.user.uid) _ready = _prepare();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _ready,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Could not load your account. Check your connection and retry.',
                ),
                TextButton(
                  onPressed: () => setState(() => _ready = _prepare()),
                  child: const Text('Retry'),
                ),
                TextButton(
                  onPressed: () => FirebaseAuth.instance.signOut(),
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        );
      }
      return widget.child;
    },
  );
}

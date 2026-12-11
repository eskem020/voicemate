import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuditAction {
  const AuditAction(this.module, this.label);
  final String module;
  final String label;
}

const auditActions = <String, AuditAction>{
  'registration': AuditAction('auth', 'Account registered'),
  'login': AuditAction('auth', 'Signed in'),
  'logout': AuditAction('auth', 'Sign-out requested'),
  'email_verification_sent': AuditAction('auth', 'Verification email sent'),
  'email_verified': AuditAction('auth', 'Email verification confirmed'),
  'translation_created': AuditAction('translation', 'Translation saved'),
  'translation_deleted': AuditAction('translation', 'Translation deleted'),
  'history_cleared': AuditAction('translation', 'Translation history cleared'),
  'correction_saved': AuditAction('correction', 'Learned correction saved'),
  'correction_deleted': AuditAction('correction', 'Learned correction removed'),
  'corrections_reset': AuditAction('correction', 'Learned patterns reset'),
  'training_started': AuditAction('training', 'Voice training started'),
  'training_completed': AuditAction('training', 'Voice training completed'),
  'training_failed': AuditAction('training', 'Voice training failed'),
  'profile_updated': AuditAction('profile', 'Profile updated'),
  'email_change_requested': AuditAction('profile', 'Email change requested'),
  'account_deletion_requested': AuditAction('profile', 'Account deletion requested'),
  'feedback_submitted': AuditAction('feedback', 'Feedback submitted'),
  'badge_created': AuditAction('badges', 'Badge created'),
  'badge_updated': AuditAction('badges', 'Badge updated'),
  'badge_deleted': AuditAction('badges', 'Badge deleted'),
  'user_data_deleted': AuditAction('users', 'User data deleted'),
  'badge_earned': AuditAction('progress', 'Badge earned'),
  'level_updated': AuditAction('progress', 'Level updated'),
  'streak_updated': AuditAction('progress', 'Streak milestone recorded'),
  'challenge_completed': AuditAction('progress', 'Challenge completed'),
  'cloud_synced': AuditAction('cloud', 'Cloud records synchronized'),
};

String normalizeAuditSearch(String text) =>
    text.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');

List<String> auditSearchTokens(Iterable<String> fields) {
  final result = <String>{};
  for (final field in fields) {
    final normalized = normalizeAuditSearch(field);
    for (final term in [normalized, ...normalized.split(RegExp(r'[^a-z0-9@._-]+'))]) {
      final end = term.length.clamp(0, 48);
      for (var i = 2; i <= end; i++) {
        result.add(term.substring(0, i));
        if (result.length >= 240) return result.toList();
      }
    }
  }
  return result.toList();
}

class AuditService {
  static const administratorUid = 'voicemate-it415-acido-admin';

  /// Appends an event; notification and event share one atomic Firestore batch.
  /// This instruments application actions, not privileged out-of-band IAM writes.
  static Future<bool> record({
    required String action,
    String recordId = '',
    String status = 'success',
    String? description,
    Map<String, String>? notification,
    WriteBatch? batch,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    final definition = auditActions[action];
    if (definition == null) throw ArgumentError.value(action, 'action');
    if (!const ['success', 'failure', 'info'].contains(status)) {
      throw ArgumentError.value(status, 'status');
    }
    final token = await user.getIdTokenResult();
    final email = (token.claims?['email'] ?? user.email ?? '').toString();
    final name = (token.claims?['name'] ?? email).toString();
    final role = user.uid == administratorUid ? 'admin' : 'user';
    final db = FirebaseFirestore.instance;
    final event = db.collection('activity_logs').doc();
    final write = batch ?? db.batch();
    write.set(event, {
      'userId': user.uid,
      'userName': name,
      'userEmail': email,
      'userRole': role,
      'action': action,
      'module': definition.module,
      'description': description ?? definition.label,
      'recordId': recordId,
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
      'notificationId': notification == null ? '' : event.id,
      'searchTokens': auditSearchTokens([name, email, definition.label, action, recordId]),
    });
    if (notification != null) {
      final ref = role == 'admin'
          ? db.collection('notifications').doc(event.id)
          : db.collection('users').doc(user.uid).collection('notifications').doc(event.id);
      write.set(ref, {
        ...notification,
        'auditLogId': event.id,
        'timestamp': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'time': FieldValue.serverTimestamp(),
        'isRead': false,
        'read': false,
        if (role == 'admin') ...{
          'type': 'activity',
          'userId': user.uid,
          'userName': name,
          'userEmail': email,
          'details': {'action': action, 'module': definition.module},
        },
      });
    }
    await write.commit();
    return true;
  }

  /// Auth has already succeeded, or an action cannot be rolled back on log failure.
  static Future<bool> tryRecord({
    required String action,
    String recordId = '',
    String status = 'success',
    Map<String, String>? notification,
  }) async {
    try {
      return await record(action: action, recordId: recordId, status: status, notification: notification);
    } catch (_) {
      debugPrint('Activity log could not be saved for $action.');
      return false;
    }
  }
}

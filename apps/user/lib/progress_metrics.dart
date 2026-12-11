import 'package:cloud_firestore/cloud_firestore.dart';

/// Training days use Manila time on every device.
DateTime trainingDate(DateTime now) {
  final manila = now.toUtc().add(const Duration(hours: 8));
  return DateTime.utc(manila.year, manila.month, manila.day);
}

String trainingDayKey(DateTime now) => trainingDate(now).toIso8601String().substring(0, 10);

int activeTrainingStreak(Map<String, dynamic> data, DateTime now) {
  final last = data['lastTrainingDay'];
  final today = trainingDayKey(now);
  final yesterday = trainingDate(now).subtract(const Duration(days: 1)).toIso8601String().substring(0, 10);
  if (last != today && last != yesterday) return 0;
  return ((data['trainingStreak'] as num?)?.toInt() ?? 0).clamp(0, 1000000);
}

Map<String, dynamic> trainingDayUpdate(Map<String, dynamic> data, DateTime now) {
  final today = trainingDayKey(now);
  final active = activeTrainingStreak(data, now);
  final next = data['lastTrainingDay'] == today ? (active > 0 ? active : 1) : active + 1;
  final longest = (data['longestStreak'] as num?)?.toInt() ?? 0;
  return {'trainingStreak': next, 'streak': next, 'lastTrainingDay': today,
    'longestStreak': next > longest ? next : longest};
}

/// Both correction entry points use this transaction. Editing an existing word
/// counts as practice, but does not award another newly taught word.
Future<void> saveLearnedCorrection(FirebaseFirestore db, String uid,
    String wrong, String correct, {DateTime? now}) async {
  final user = db.collection('users').doc(uid);
  final correction = user.collection('corrections').doc(wrong);
  final instant = now ?? DateTime.now();
  await db.runTransaction((tx) async {
    final previous = await tx.get(correction);
    final profile = await tx.get(user);
    final data = profile.data() ?? <String, dynamic>{};
    final training = Map<String, dynamic>.from(data['training'] as Map? ?? {});
    tx.set(correction, {'wrong': wrong, 'correct': correct, 'source': 'user',
      'updatedAt': FieldValue.serverTimestamp()});
    final update = <String, dynamic>{
      ...trainingDayUpdate(data, instant),
      'wordsAdded': ((data['wordsAdded'] as num?)?.toInt() ?? 0) + (previous.exists ? 0 : 1),
      'training': {
        ...training,
        'correctionCount': ((training['correctionCount'] as num?)?.toInt() ?? 0) + (previous.exists ? 0 : 1),
        'lastTrainedAt': FieldValue.serverTimestamp(),
      },
    };
    if (profile.exists) {
      tx.update(user, update);
    } else {
      tx.set(user, update);
    }
  });
}

Future<void> removeLearnedCorrection(FirebaseFirestore db, String uid, String documentId) async {
  final user = db.collection('users').doc(uid);
  final correction = user.collection('corrections').doc(documentId);
  await db.runTransaction((tx) async {
    final previous = await tx.get(correction);
    final profile = await tx.get(user);
    if (!previous.exists) return;
    tx.delete(correction);
    if (!profile.exists) return;
    final training = Map<String, dynamic>.from(profile.data()?['training'] as Map? ?? {});
    final count = (training['correctionCount'] as num?)?.toInt() ?? 0;
    tx.update(user, {'training': {...training, 'correctionCount': count > 0 ? count - 1 : 0}});
  });
}

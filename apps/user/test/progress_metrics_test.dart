import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homepage/progress_metrics.dart';
void main() {
  test('Training days follow Manila midnight on every device', () {
    expect(trainingDayKey(DateTime.utc(2026, 12, 10, 15, 59)), '2026-12-10');
    expect(trainingDayKey(DateTime.utc(2026, 12, 10, 16)), '2026-12-11');
  });
  test('Same-day practice does not inflate streak, gaps expire it', () {
    final day = DateTime.utc(2026, 12, 11, 4);
    final data = {'lastTrainingDay': '2026-12-11', 'trainingStreak': 3, 'longestStreak': 8};
    expect(trainingDayUpdate(data, day)['trainingStreak'], 3);
    expect(trainingDayUpdate(data, day.add(const Duration(days: 1)))['trainingStreak'], 4);
    expect(activeTrainingStreak(data, day.add(const Duration(days: 2))), 0);
    expect(trainingDayUpdate(data, day.add(const Duration(days: 2))),
      {'trainingStreak': 1, 'streak': 1, 'lastTrainingDay': '2026-12-13', 'longestStreak': 8});
    expect(activeTrainingStreak({'trainingStreak': 99}, day), 0);
  });
  test('First correction and practice counters commit together; edits do not award a second word', () async {
    final db = FakeFirebaseFirestore();
    final day = DateTime.utc(2026, 12, 11, 4);
    await saveLearnedCorrection(db, 'user-one', 'kea', 'tea', now: day);
    final ref = db.collection('users').doc('user-one');
    var data = (await ref.get()).data()!;
    expect(data['wordsAdded'], 1);
    expect(data['trainingStreak'], 1);
    expect(data['streak'], 1);
    expect(data['training']['correctionCount'], 1);
    await saveLearnedCorrection(db, 'user-one', 'kea', 'tree', now: day);
    data = (await ref.get()).data()!;
    expect(data['wordsAdded'], 1);
    expect(data['training']['correctionCount'], 1);
    expect(data['trainingStreak'], 1);
    expect((await ref.collection('corrections').doc('kea').get()).data()!['correct'], 'tree');
    await saveLearnedCorrection(db, 'user-one', 'wawa', 'water', now: day.add(const Duration(days: 1)));
    data = (await ref.get()).data()!;
    expect(data['wordsAdded'], 2);
    expect(data['trainingStreak'], 2);
    expect(data['longestStreak'], 2);
  });
  test('Practicing an older word starts a real training day without inventing past activity', () async {
    final db = FakeFirebaseFirestore();
    final ref = db.collection('users').doc('legacy-user');
    await ref.set({'wordsAdded': 4, 'trainingStreak': 9, 'longestStreak': 12, 'training': {'correctionCount': 4}});
    await ref.collection('corrections').doc('kea').set({'wrong': 'kea', 'correct': 'tea'});
    await saveLearnedCorrection(db, 'legacy-user', 'kea', 'tea', now: DateTime.utc(2026, 12, 11));
    final data = (await ref.get()).data()!;
    expect(data['wordsAdded'], 4);
    expect(data['trainingStreak'], 1);
    expect(data['longestStreak'], 12);
  });
  test('Deleting a correction is idempotent and preserves lifetime words and longest streak', () async {
    final db = FakeFirebaseFirestore();
    await saveLearnedCorrection(db, 'delete-user', 'kea', 'tea', now: DateTime.utc(2026, 12, 11));
    await removeLearnedCorrection(db, 'delete-user', 'kea');
    await removeLearnedCorrection(db, 'delete-user', 'kea');
    final data = (await db.collection('users').doc('delete-user').get()).data()!;
    expect(data['training']['correctionCount'], 0);
    expect(data['wordsAdded'], 1);
    expect(data['longestStreak'], 1);
  });

}

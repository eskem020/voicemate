import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homepage/cloud.dart';
import 'package:shared_preferences/shared_preferences.dart';
class TestUser implements User {
  @override String get uid => 'cloud-test';
  @override dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
class TestAuth implements FirebaseAuth {
  @override User get currentUser => TestUser();
  @override dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
void main() {
  testWidgets('Cloud refreshes cached counts on entry and follows live additions and deletions', (tester) async {
    SharedPreferences.setMockInitialValues({'clefttune_synced_cloud-test': true});
    final db = FakeFirebaseFirestore();
    final user = db.collection('users').doc('cloud-test');
    await user.set({'translationCount': 0, 'correctionCount': 0});
    await user.collection('corrections').doc('one').set({'wrong': 'kea', 'correct': 'tea'});
    await db.collection('translations').doc('mine').set({'userId': 'cloud-test', 'text': 'Test'});
    await db.collection('translations').doc('other').set({'userId': 'other', 'text': 'Other user'});
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Cloud(firestore: db, auth: TestAuth()))));
    await tester.pumpAndSettle();
    var data = (await user.get()).data()!;
    expect(data['correctionCount'], 1);
    expect(data['translationCount'], 1);
    await user.collection('corrections').doc('two').set({'wrong': 'wawa', 'correct': 'water'});
    await tester.pumpAndSettle();
    expect((await user.get()).data()!['correctionCount'], 2);
    await user.collection('corrections').doc('one').delete();
    await db.collection('translations').doc('mine').delete();
    await tester.pumpAndSettle();
    data = (await user.get()).data()!;
    expect(data['correctionCount'], 1);
    expect(data['translationCount'], 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await user.collection('corrections').doc('two').delete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

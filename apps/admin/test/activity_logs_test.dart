import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voicemate_admin/activity_logs.dart';
class EventDoc implements QueryDocumentSnapshot<Map<String, dynamic>> {
  @override String get id => 'event-123';
  @override Map<String, dynamic> data() => {
    'userId': 'test-actor', 'userName': 'Evaluator', 'userEmail': 'evaluator@example.com',
    'userRole': 'user', 'module': 'auth', 'action': 'login', 'description': 'Signed in',
    'recordId': '', 'status': 'success', 'notificationId': '',
    'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 11, 1, 2, 3)),
  };
  @override dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
class OneEvent extends EmptyEvents {
  @override List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => [EventDoc()];
}
class EmptyEvents implements QuerySnapshot<Map<String, dynamic>> {
  @override List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => [];
  @override dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
void main() {
  testWidgets('Audit search debounces, filters reset, and records remain read-only', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final requests = <List<String>>[];
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ActivityLogsPage(
      loadEvents: (search, module, role, status, cursor) {
        requests.add([search, module, role, status]);
        return Stream.value(EmptyEvents());
      },
    ))));
    await tester.pumpAndSettle();
    expect(find.text('No matching activity logs.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  SIGNED  ');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(requests.last.first, 'signed');
    await tester.tap(find.text('All roles'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('admin').last);
    await tester.pumpAndSettle();
    expect(requests.last[2], 'admin');
    await tester.tap(find.text('Reset filters'));
    await tester.pumpAndSettle();
    expect(requests.last, ['', '', '', '']);
    expect(find.byIcon(Icons.delete), findsNothing);
    expect(find.byIcon(Icons.edit), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Audit controls fit a phone screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ActivityLogsPage(
      loadEvents: (_, _, _, _, _) => Stream.value(EmptyEvents()),
    ))));
    await tester.pumpAndSettle();
    expect(find.text('No matching activity logs.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Audit row opens complete read-only details with Manila time', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ActivityLogsPage(
      loadEvents: (_, _, _, _, _) => Stream.value(OneEvent()),
    ))));
    await tester.pumpAndSettle();
    expect(find.text('2026-12-11\n09:02:03'), findsOneWidget);
    await tester.tap(find.text('Signed in'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Event ID: event-123'), findsOneWidget);
    expect(find.textContaining('evaluator@example.com'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

}

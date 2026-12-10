import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homepage/nlp_service.dart';

class SignedOutAuth extends FirebaseAuthPlatform {
  @override
  FirebaseAuthPlatform delegateFor({required FirebaseApp app}) => this;
  @override
  FirebaseAuthPlatform setInitialValues({
    dynamic currentUser,
    String? languageCode,
  }) => this;
  @override
  UserPlatform? get currentUser => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Firebase.initializeApp();
    FirebaseAuthPlatform.instance = SignedOutAuth();
  });
  final nlp = NlpService();
  test('Text similarity handles identical and unrelated input', () {
    expect(nlp.calculateSimilarity('hello', 'hello'), 1.0);
    expect(nlp.calculateSimilarity('cat', 'dog'), 0.0);
    expect(nlp.calculateSimilarity('', ''), 1.0);
    expect(nlp.calculateSimilarity('', 'hello'), 0.0);
  });
  test('Speech confidence rejects unusable recognition results', () {
    expect(nlp.isReliableSpeechResult('hello', 0.9), isTrue);
    expect(nlp.isReliableSpeechResult('hello', 0.1), isFalse);
    expect(nlp.isReliableSpeechResult(' ', 0.9), isFalse);
  });
  test('Learned corrections apply to whole words and can be removed', () async {
    await nlp.learnPattern('kea', 'tea');
    final learned = await nlp.correct('KEA and keanu');
    expect(learned['corrected'], 'tea and keanu');
    await nlp.forgetPattern('kea', 'tea');
    expect((await nlp.correct('kea'))['corrected'], 'kea');
  });
  test('Unavailable cloud correction preserves recognized text', () async {
    final result = await nlp.correct('hello world');
    expect(result['corrected'], 'hello world');
  });
}

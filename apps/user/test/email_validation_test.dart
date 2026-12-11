import 'package:flutter_test/flutter_test.dart';
import '../lib/email_validation.dart';

void main() {
  test('sign-up and recovery accept tagged Gmail and ordinary account emails', () {
    expect(isValidAccountEmail('person+voicemateit415@gmail.com'), isTrue);
    expect(isValidAccountEmail('first.last@example.edu.ph'), isTrue);
  });

  test('account email validation still rejects malformed input', () {
    for (final email in ['', 'person', 'person@example', 'a@@example.com',
      'first last@example.com', 'person+tag@']) {
      expect(isValidAccountEmail(email), isFalse, reason: email);
    }
  });
}

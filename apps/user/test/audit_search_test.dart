import 'package:flutter_test/flutter_test.dart';
import 'package:homepage/audit_service.dart';
void main() {
  test('Search finds mixed-case names, email and action word prefixes', () {
    final tokens = auditSearchTokens(['Jenny Mae', 'Person@Example.com', 'Translation saved', 'record-92']);
    expect(tokens, containsAll(['jenny', 'mae', 'person@exa', 'translat', 'sav', 'record-92']));
    expect(tokens, isNot(contains('enny')));
    expect(normalizeAuditSearch('  Jenny   MAE  '), 'jenny mae');
  });
  test('Search bounds prevent oversized documents and duplicate prefixes', () {
    final tokens = auditSearchTokens(List.generate(100, (i) => '$i-${'x' * 200}'));
    expect(tokens.length, lessThanOrEqualTo(240));
    expect(tokens.every((s) => s.length >= 2 && s.length <= 48), isTrue);
    expect(tokens.toSet().length, tokens.length);
    expect(auditSearchTokens(['', 'a']), isEmpty);
  });
}

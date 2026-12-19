import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';
import 'package:jalon/logic/self_test.dart';

void main() {
  test('chaque vérification est jugée, un échec ne coupe pas les suivantes', () async {
    final vBefore = ActivityLog.current;
    final vLog = ActivityLog.current = ActivityLog();
    addTearDown(() => ActivityLog.current = vBefore);

    final vResults = await runSelfTest([
      SelfCheck('data', () async => '3 éléments'),
      SelfCheck('pdf', () async => throw const FormatException('secret')),
      SelfCheck('journal', () async => 'ok'),
    ]);

    expect(vResults.map((pResult) => pResult.ok), [true, false, true]);
    expect(vResults[1].detail, 'FormatException');
    expect(vLog.entries(pProblemsOnly: true).length, 2);
    expect(vLog.text, isNot(contains('secret')));
    expect(vLog.text, contains('pdf : échec, FormatException'));
  });

  test('sans échec, le test se termine sur « tout va bien »', () async {
    final vBefore = ActivityLog.current;
    final vLog = ActivityLog.current = ActivityLog();
    addTearDown(() => ActivityLog.current = vBefore);

    await runSelfTest([SelfCheck('a', () async => 'ok')]);

    expect(vLog.entries().first.message, startsWith('#1 tout va bien'));
    expect(vLog.entries(pProblemsOnly: true), isEmpty);
  });
}

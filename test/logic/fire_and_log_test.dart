import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';
import 'package:jalon/logic/fire_and_log.dart';

void main() {
  test('l\'échec d\'une tâche lancée sans attente est noté avec son contexte', () async {
    final vBefore = ActivityLog.current;
    ActivityLog.current = ActivityLog();
    addTearDown(() => ActivityLog.current = vBefore);

    fireAndLog('lecture du PDF', Future<void>.error(const FormatException('secret')));
    await Future<void>.delayed(Duration.zero);

    final vEntry = ActivityLog.current.entries().single;
    expect(vEntry.topic, 'erreurs');
    expect(vEntry.message, 'lecture du PDF : FormatException');
    expect(ActivityLog.current.text, isNot(contains('secret')));
  });

  test('une tâche réussie ne note rien', () async {
    final vBefore = ActivityLog.current;
    ActivityLog.current = ActivityLog();
    addTearDown(() => ActivityLog.current = vBefore);

    fireAndLog('ok', Future<void>.value());
    await Future<void>.delayed(Duration.zero);

    expect(ActivityLog.current.isEmpty, isTrue);
  });
}

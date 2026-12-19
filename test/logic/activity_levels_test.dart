import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';

void main() {
  final vNow = DateTime(2026, 12, 19, 12);

  test('la gravité s\'écrit et se relit', () {
    final vLog = ActivityLog(clock: () => vNow);
    vLog.note('a', 'info');
    vLog.note('b', 'attention', pLevel: LogLevel.warning);
    vLog.note('c', 'raté', pLevel: LogLevel.error);

    final vEntries = vLog.entries().reversed.toList();
    expect(vEntries.map((pEntry) => pEntry.level), [
      LogLevel.info,
      LogLevel.warning,
      LogLevel.error,
    ]);
    expect(vEntries[2].message, 'raté');
    expect(vLog.text, contains('[erreur] raté'));
    expect(vLog.entries(pProblemsOnly: true).length, 2);
    expect(vLog.recentProblems(vNow), 2);
    expect(vLog.recentProblems(vNow.add(const Duration(days: 3))), 0);
  });

  test('une action suivie numérote ses lignes et note sa durée', () {
    var vClock = vNow;
    final vLog = ActivityLog(clock: () => vClock);
    final vFirst = vLog.span('import', 'import pdf');
    final vSecond = vLog.span('lecture', 'relevé');
    vClock = vClock.add(const Duration(milliseconds: 250));
    vFirst.note('texte lu');
    vFirst.end('fini');
    vSecond.end('fini aussi');

    final vMessages = [for (final vEntry in vLog.entries().reversed) vEntry.message];
    expect(vMessages[0], '#1 début : import pdf');
    expect(vMessages[1], '#2 début : relevé');
    expect(vMessages[2], '#1 texte lu');
    expect(vMessages[3], '#1 fini (250 ms)');
    expect(vMessages[4], '#2 fini aussi (250 ms)');
  });

  test('le journal détaillé ne note que lorsqu\'il est activé', () {
    final vBefore = ActivityLog.current;
    final vLog = ActivityLog.current = ActivityLog(clock: () => vNow);
    addTearDown(() {
      ActivityLog.current = vBefore;
      ActivityLog.detailed = false;
    });

    noteDetail('lecture', 'ligne fine');
    expect(vLog.isEmpty, isTrue);

    ActivityLog.detailed = true;
    noteDetail('lecture', 'ligne fine');
    expect(vLog.entries().single.message, 'détail : ligne fine');
  });

  test('un arrêt non propre se reconnaît à l\'absence de passage en arrière-plan', () {
    final vLog = ActivityLog(clock: () => vNow);
    expect(vLog.endedCleanly, isTrue);
    vLog.note('ecrans', 'Appli : resumed');
    expect(vLog.endedCleanly, isFalse);
    vLog.note('ecrans', 'Appli : paused');
    expect(vLog.endedCleanly, isTrue);
    vLog.note('ecrans', 'Appli : resumed');
    vLog.note('papiers', 'quelque chose');
    expect(vLog.endedCleanly, isFalse);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';
import 'package:jalon/logic/problem_report.dart';

void main() {
  final vNow = DateTime(2026, 12, 19, 12);

  test('le rapport réunit version, état, erreurs, plantages et fin du journal', () {
    final vLog = ActivityLog(clock: () => vNow);
    vLog.note('papiers', 'Papiers rangés : 1 dossiers (+1)');
    vLog.note('photos', 'Lecture du PDF impossible : FormatException', pLevel: LogLevel.error);
    vLog.note('ecrans', 'Appli : resumed');

    final vReport = buildProblemReport(
      pLog: vLog,
      pNow: vNow,
      pFacts: ['éléments : 3'],
      pCrashLines: ['2026-12-19T11:00:00 | StateError | a'],
    );

    expect(vReport, startsWith('Rapport de problème Jalon 0.1.0'));
    expect(vReport, contains('Dernier arrêt : coupé net'));
    expect(vReport, contains('éléments : 3'));
    expect(vReport, contains('| photos | error | Lecture du PDF impossible : FormatException'));
    expect(vReport, contains('StateError'));
    expect(vReport, contains('Papiers rangés'));
  });

  test('sans problème, le rapport le dit', () {
    final vLog = ActivityLog(clock: () => vNow);
    vLog.note('ecrans', 'Appli : paused');

    final vReport = buildProblemReport(pLog: vLog, pNow: vNow);

    expect(vReport, contains('Dernier arrêt : propre'));
    expect(vReport, contains('(0, les plus récents d\'abord)\naucun'));
  });
}

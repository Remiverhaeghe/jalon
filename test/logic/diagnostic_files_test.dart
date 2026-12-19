import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';
import 'package:jalon/logic/diagnostic_files.dart';

void main() {
  final vNow = DateTime(2026, 12, 19, 22, 30);

  ActivityLog log() => ActivityLog(clock: () => vNow);

  test('rien à déposer quand tout est vide', () {
    expect(diagnosticTexts(pLog: log(), pNow: vNow), isEmpty);
  });

  test('un fichier par sujet, avec la version en tête', () {
    final vLog = log()
      ..note('reglages', 'Réglage écrit')
      ..note('pont', '2 fichier(s) déposé(s)')
      ..note('import', 'Import lu', pLevel: LogLevel.warning)
      ..note('releves', 'détail : forme')
      ..note('ecrans', 'Appli : paused');
    final vFiles = diagnosticTexts(
      pLog: vLog,
      pNow: vNow,
      pFacts: const ['éléments : 3'],
      pCrashLines: const ['plantage'],
    );

    expect(
      vFiles.keys,
      containsAll([
        'journal',
        'journal-detail',
        'journal-erreurs',
        'journal-reglages',
        'journal-reseau',
        'journal-donnees',
        'journal-ecrans',
        'rapport',
        'etat',
        'plantages',
      ]),
    );
    expect(vFiles['journal-reglages'], contains('Réglage écrit'));
    expect(vFiles['journal-reglages'], isNot(contains('déposé')));
    expect(vFiles['journal-erreurs'], contains('[avert] Import lu'));
    expect(vFiles['journal-detail'], contains('forme'));
    expect(vFiles['etat'], contains('éléments : 3'));
    expect(vFiles['journal']!.startsWith('Jalon '), isTrue);
  });

  test('sans erreur ni détail : le fichier d\'erreurs le dit, pas de fichier de détail', () {
    final vFiles = diagnosticTexts(pLog: log()..note('ecrans', 'Appli : resumed'), pNow: vNow);

    expect(vFiles.containsKey('journal-detail'), isFalse);
    expect(vFiles.containsKey('journal-reglages'), isFalse);
    expect(vFiles['journal-erreurs'], contains('aucun avertissement'));
    expect(vFiles.containsKey('etat'), isFalse);
  });

  test('un plantage seul part sans journal', () {
    final vFiles = diagnosticTexts(pLog: log(), pNow: vNow, pCrashLines: const ['x']);

    expect(vFiles.keys, ['plantages']);
  });
}

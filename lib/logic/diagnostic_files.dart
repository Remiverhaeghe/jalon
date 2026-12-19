/// Les fichiers de diagnostic déposés sur le PC, un par sujet comme dans Home : plus un seul gros
/// journal où l'on peut passer à côté d'une ligne. Jamais de nom, de montant, d'adresse ni de jeton :
/// seulement ce que le journal contient déjà.
library;

import 'activity_log.dart';
import 'app_version.dart';
import 'problem_report.dart';

/// Sujets du journal rangés dans chaque fichier thématique.
const diagnosticTopicGroups = <String, Set<String>>{
  'journal-reglages': {'reglages', 'promotion'},
  'journal-reseau': {'pont', 'synchro', 'partage', 'envoi-semaine'},
  'journal-donnees': {'elements', 'import', 'releves', 'sauvegarde', 'photos'},
  'journal-ecrans': {'ecrans'},
};

String _lines(Iterable<ActivityEntry> pEntries) => [
  for (final vEntry in pEntries.toList().reversed)
    activityLine(vEntry.at, vEntry.topic, vEntry.message, pLevel: vEntry.level),
].join('\n');

/// Fichiers du diagnostic : sujet du nom de fichier → texte (version en tête). Vide quand le
/// journal l'est et qu'aucun plantage n'est noté.
Map<String, String> diagnosticTexts({
  required ActivityLog pLog,
  required DateTime pNow,
  List<String> pFacts = const [],
  List<String> pCrashLines = const [],
}) {
  if (pLog.isEmpty && pCrashLines.isEmpty) {
    return const {};
  }
  final vAll = pLog.entries();
  final vOut = <String, String>{};
  void add(String pTopic, String pText) => vOut[pTopic] = withVersionHeader(pText);

  if (!pLog.isEmpty) {
    add('journal', pLog.text);
    final vDetails = vAll.where((pEntry) => pEntry.message.contains('détail : '));
    if (vDetails.isNotEmpty) {
      add('journal-detail', _lines(vDetails));
    }
    final vProblems = vAll.where((pEntry) => pEntry.level != LogLevel.info);
    add('journal-erreurs', vProblems.isEmpty ? 'aucun avertissement ni erreur' : _lines(vProblems));
    for (final vGroup in diagnosticTopicGroups.entries) {
      final vEntries = vAll.where((pEntry) => vGroup.value.contains(pEntry.topic));
      if (vEntries.isNotEmpty) {
        add(vGroup.key, _lines(vEntries));
      }
    }
    add(
      'rapport',
      buildProblemReport(pLog: pLog, pNow: pNow, pFacts: pFacts, pCrashLines: pCrashLines),
    );
  }
  if (pFacts.isNotEmpty) {
    add('etat', pFacts.join('\n'));
  }
  if (pCrashLines.isNotEmpty) {
    add('plantages', pCrashLines.join('\n'));
  }

  return vOut;
}

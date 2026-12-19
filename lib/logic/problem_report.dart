/// Rapport de problème : tout ce qu'il faut pour comprendre ce qui s'est passé, dans un seul texte,
/// sans nom, montant, adresse ni valeur de réglage.
library;

import 'activity_log.dart';
import 'app_version.dart';

/// Texte du rapport : version, état des données (nombres seulement), réglages changés (leurs
/// noms), avertissements et erreurs récents, plantages, puis la fin du journal.
String buildProblemReport({
  required ActivityLog pLog,
  required DateTime pNow,
  List<String> pFacts = const [],
  List<String> pCrashLines = const [],
  int pTail = 60,
}) {
  String line(ActivityEntry pEntry) =>
      '${pEntry.at.toIso8601String().split('.').first} | ${pEntry.topic} | ${pEntry.level.name} | '
      '${pEntry.message}';

  final vProblems = pLog.entries(pProblemsOnly: true).take(30).toList();
  final vTail = pLog.entries().take(pTail).toList().reversed;
  final vOut = StringBuffer()
    ..writeln('Rapport de problème Jalon $appVersionFull')
    ..writeln('Édité le ${pNow.toIso8601String().split('.').first}')
    ..writeln(
      pLog.endedCleanly
          ? 'Dernier arrêt : propre'
          : 'Dernier arrêt : coupé net (appli tuée ou plantage)',
    )
    ..writeln()
    ..writeln('== État des données');
  for (final vFact in pFacts) {
    vOut.writeln(vFact);
  }
  vOut
    ..writeln()
    ..writeln('== Avertissements et erreurs (${vProblems.length}, les plus récents d\'abord)');
  if (vProblems.isEmpty) {
    vOut.writeln('aucun');
  }
  for (final vEntry in vProblems) {
    vOut.writeln(line(vEntry));
  }
  vOut
    ..writeln()
    ..writeln('== Plantages');
  if (pCrashLines.isEmpty) {
    vOut.writeln('aucun');
  }
  for (final vLine in pCrashLines) {
    vOut.writeln(vLine);
  }
  vOut
    ..writeln()
    ..writeln('== Dernières lignes du journal');
  for (final vEntry in vTail) {
    vOut.writeln(line(vEntry));
  }

  return vOut.toString();
}

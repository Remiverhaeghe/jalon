import '../storage/paper_store.dart';
import 'papers.dart';

/// Un papier attendu depuis plusieurs mois et toujours absent.
class LatePaper {
  const LatePaper({required this.folder, required this.missing, required this.months});

  final PaperFolder folder;
  final MissingPaper missing;

  /// Mois entiers écoulés depuis la période attendue.
  final int months;
}

/// Papiers attendus depuis au moins [pMinMonths] mois, du plus en retard au moins en retard. Un
/// papier unique (pièce d'identité) compte à partir de la date de début de la règle.
List<LatePaper> latePapers(PaperData pData, DateTime pNow, {int pMinMonths = 2}) {
  final vMissing = findMissing(pData.rules, pData.papers, pNow);
  final rLate = <LatePaper>[];
  for (final vItem in vMissing) {
    final vMatches = pData.folders.where((pFolder) => pFolder.id == vItem.rule.folderId);
    if (vMatches.isEmpty) {
      continue;
    }
    final vMonths = (pNow.year - vItem.period.year) * 12 + pNow.month - vItem.period.month;
    if (vMonths >= pMinMonths) {
      rLate.add(LatePaper(folder: vMatches.first, missing: vItem, months: vMonths));
    }
  }
  rLate.sort((pA, pB) => pB.months.compareTo(pA.months));

  return rLate;
}

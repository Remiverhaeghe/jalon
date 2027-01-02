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

/// Un papier annuel dont le dernier exemplaire date d'au moins un an de trop.
class StalePaper {
  const StalePaper({required this.folder, required this.kind, required this.year});

  final PaperFolder folder;
  final PaperKind kind;

  /// Année du dernier exemplaire rangé.
  final int year;
}

/// Années d'écart à partir desquelles un papier annuel est vieilli : l'avis d'impôt arrive l'été de
/// l'année suivante, l'attestation, le relevé d'assurance vie et le relevé de retraite dès le printemps.
const _staleAfterYears = {
  PaperKind.taxNotice: 2,
  PaperKind.insuranceCertificate: 1,
  PaperKind.carInsurance: 1,
  PaperKind.lifeInsurance: 1,
  PaperKind.pensionStatement: 1,
};

/// Papiers annuels rangés dont le dernier exemplaire est trop ancien, pour rappeler d'en ajouter un
/// plus récent. Un papier qu'une règle réclame déjà n'est pas répété ici, et rien n'est dit avant
/// avril pour ce qui s'attend au début de l'année.
List<StalePaper> stalePapers(PaperData pData, DateTime pNow) {
  final rStale = <StalePaper>[];
  for (final vFolder in pData.folders) {
    for (final vEntry in _staleAfterYears.entries) {
      final vOwn = [
        for (final vPaper in pData.papers)
          if (vPaper.folderId == vFolder.id && vPaper.kind == vEntry.key && !vPaper.archived)
            vPaper,
      ];
      if (vOwn.isEmpty) {
        continue;
      }
      final vYear = vOwn.map((pOne) => pOne.period.year).reduce((pA, pB) => pA > pB ? pA : pB);
      final vGap = pNow.year - vYear;
      final vRuled = pData.rules.any(
        (pRule) => pRule.folderId == vFolder.id && pRule.kind == vEntry.key,
      );
      if (!vRuled && (vGap > vEntry.value || (vGap == vEntry.value && pNow.month >= 4))) {
        rStale.add(StalePaper(folder: vFolder, kind: vEntry.key, year: vYear));
      }
    }
  }

  return rStale;
}

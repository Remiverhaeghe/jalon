/// Les justificatifs de revenus d'un dossier de prêt ou de location : le contrat de travail, le
/// dernier avis d'impôt et les trois derniers bulletins, dans cet ordre, chacun avec son fichier.
library;

import 'papers.dart';

/// Nombre de bulletins demandés d'ordinaire.
const incomeProofPayslips = 3;

/// Les papiers à réunir, parmi [pPapers] (ceux d'une seule personne), au jour [pNow] : le contrat le
/// plus récent, l'avis d'impôt de l'année la plus récente, puis les [incomeProofPayslips] derniers
/// bulletins jusqu'à [pNow], du plus ancien au plus récent. Seuls comptent les papiers avec fichier
/// et sans ancienne version remplacée.
List<Paper> incomeProofPapers(Iterable<Paper> pPapers, DateTime pNow) {
  final vKept = [
    for (final vPaper in pPapers)
      if (vPaper.proof != null && !vPaper.archived) vPaper,
  ];
  Paper? latest(PaperKind pKind) {
    final vOfKind = [
      for (final vPaper in vKept)
        if (vPaper.kind == pKind) vPaper,
    ]..sort((pA, pB) => pA.period.compareTo(pB.period));

    return vOfKind.lastOrNull;
  }

  final vSlips = [
    for (final vPaper in vKept)
      if (vPaper.kind == PaperKind.payslip && !vPaper.period.isAfter(pNow)) vPaper,
  ]..sort((pA, pB) => pA.period.compareTo(pB.period));
  final vContract = latest(PaperKind.employmentContract);
  final vNotice = latest(PaperKind.taxNotice);

  return [
    ?vContract,
    ?vNotice,
    ...vSlips.skip(vSlips.length > incomeProofPayslips ? vSlips.length - incomeProofPayslips : 0),
  ];
}

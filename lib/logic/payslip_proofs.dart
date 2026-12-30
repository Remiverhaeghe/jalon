/// Les bulletins d'une année qui ont un fichier gardé, dans l'ordre des mois, pour les réunir en un
/// seul PDF.
library;

import 'papers.dart';

/// Les papiers « bulletin » de [pYear] qui ont un fichier, sans les anciennes versions remplacées,
/// du plus ancien au plus récent ; deux papiers du même mois restent tous deux.
List<Paper> payslipProofsOfYear(Iterable<Paper> pPapers, int pYear) {
  final rPapers = [
    for (final vPaper in pPapers)
      if (vPaper.kind == PaperKind.payslip &&
          !vPaper.archived &&
          vPaper.proof != null &&
          vPaper.period.year == pYear)
        vPaper,
  ]..sort((pA, pB) => pA.period.compareTo(pB.period));

  return rPapers;
}

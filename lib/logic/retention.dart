/// Durée de conservation d'un papier d'après les repères courants (bulletins de paie à vie, quittance
/// de loyer 3 ans, factures et relevés 5 ans, avis d'impôt 3 ans…). Un repère pour ranger, pas un
/// avis juridique : en cas de litige ou de dossier en cours, on garde plus longtemps.
library;

import 'papers.dart';

/// Années à garder après la fin de la période du papier ; null pour « sans limite ».
int? retentionYears(PaperKind pKind) => switch (pKind) {
  PaperKind.payslip => null,
  PaperKind.identity => null,
  PaperKind.lifeInsurance => null,
  PaperKind.pensionStatement => null,
  PaperKind.employmentContract => null,
  PaperKind.investmentSheet => null,
  PaperKind.loan => null,
  PaperKind.subscriptionContract => null,
  PaperKind.carPaper => null,
  PaperKind.carInsurance => 2,
  PaperKind.savingsStatement => null,
  PaperKind.other => null,
  PaperKind.rentReceipt => 3,
  PaperKind.taxNotice => 3,
  PaperKind.energyCheque => 3,
  PaperKind.insuranceCertificate => 2,
  PaperKind.phoneBill => 1,
  PaperKind.energyBill => 5,
  PaperKind.bankStatement => 5,
};

/// Dernier jour de conservation de [pPaper] ; null quand il se garde sans limite. Compte à partir
/// de la fin de sa période : le mois pour un papier mensuel, l'année pour un papier annuel.
DateTime? keepUntil(Paper pPaper) {
  final vYears = retentionYears(pPaper.kind);
  if (vYears == null) {
    return null;
  }
  final vPeriod = pPaper.period;

  // Le jour 0 du mois suivant est le dernier jour du mois, même un 29 février qui n'existe plus
  return switch (pPaper.kind.cadence) {
    PaperCadence.yearly => DateTime(vPeriod.year + vYears, 12, 31),
    PaperCadence.monthly ||
    PaperCadence.once => DateTime(vPeriod.year + vYears, vPeriod.month + 1, 0),
  };
}

/// Vrai quand le délai de conservation de [pPaper] est passé au jour [pNow].
bool isPastRetention(Paper pPaper, DateTime pNow) {
  final vLast = keepUntil(pPaper);

  return vLast != null && DateTime(pNow.year, pNow.month, pNow.day).isAfter(vLast);
}

/// Papiers de [pPapers] qu'on peut jeter ou archiver, du plus ancien au plus récent.
List<Paper> pastRetention(List<Paper> pPapers, DateTime pNow) => [
  for (final vPaper in pPapers)
    if (isPastRetention(vPaper, pNow)) vPaper,
]..sort((pA, pB) => pA.period.compareTo(pB.period));

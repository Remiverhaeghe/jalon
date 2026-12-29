/// Alerte de rachat : un crédit dont le taux dépasse nettement les taux du marché, avec ce qu'un
/// rachat ferait gagner une fois les frais retirés.
library;

import 'loans.dart';

/// Taux moyen des crédits immobiliers en novembre 2026 (Crédit Logement), en points de base ; un
/// repère, qui change chaque mois.
const marketLoanRateBp = 366;

/// Écart de taux à partir duquel un rachat vaut d'être regardé : un point.
const refinanceGapBp = 100;

/// Frais de dossier d'un nouveau prêt, en centimes : un repère courant.
const refinanceFileFeesCents = 100000;

/// Ce qu'un rachat de [pLoan] au taux du marché ferait gagner au jour [pNow], ou null quand le taux
/// n'est pas assez haut, qu'il reste moins de trois ans ou que le gain est nul une fois les frais
/// retirés. Les frais sont l'indemnité de remboursement anticipé (six mois d'intérêts, au plus 3 %
/// du capital) plus les frais de dossier.
({int gainCents, int newPaymentCents})? refinanceAlert(
  Loan pLoan,
  DateTime pNow, {
  int pMarketBp = marketLoanRateBp,
}) {
  final vState = loanState(pLoan, pNow);
  if (vState.finished ||
      vState.paymentsLeft < 36 ||
      pLoan.rateBp < pMarketBp + refinanceGapBp) {
    return null;
  }
  final vSixMonths = (vState.remainingCents * pLoan.rateBp / 20000).round();
  final vThree = (vState.remainingCents * 3 / 100).round();
  final vFees = (vSixMonths < vThree ? vSixMonths : vThree) + refinanceFileFeesCents;
  final vResult = refinance(pLoan, pNow, pMarketBp, pFeesCents: vFees);
  if (vResult == null || vResult.gainCents <= 0) {
    return null;
  }

  return (gainCents: vResult.gainCents, newPaymentCents: vResult.newPaymentCents);
}

/// Ce que les crédits de [pLoans] coûtent dans l'année [pYear] : intérêts et assurance (le total de
/// l'assurance lu du tableau, réparti sur la durée).
({int interestCents, int insuranceCents}) loansYearCost(Iterable<Loan> pLoans, int pYear) {
  var vInterest = 0;
  var vInsurance = 0;
  for (final vLoan in pLoans) {
    final vInterestOfYear = loanInterestInYear(vLoan, pYear);
    vInterest += vInterestOfYear;
    final vLast = DateTime(vLoan.firstPayment.year, vLoan.firstPayment.month + vLoan.months - 1);
    final vRunning = vLoan.firstPayment.year <= pYear && vLast.year >= pYear;
    if (vRunning && vLoan.months > 0) {
      vInsurance += (vLoan.insuranceCents * 12 / vLoan.months).round();
    }
  }

  return (interestCents: vInterest, insuranceCents: vInsurance);
}

/// Mois d'assurance emprunteur qui restent à [pLoan] au jour [pNow] ; négatif ou nul quand elle est
/// finie ; null quand la date de fin n'est pas connue.
int? insuranceMonthsLeft(Loan pLoan, DateTime pNow) {
  final vEnd = pLoan.insuranceEnd;
  if (vEnd == null) {
    return null;
  }

  return (vEnd.year * 12 + vEnd.month) - (pNow.year * 12 + pNow.month);
}

/// Au-dessous de ce nombre de mois, la fin de l'assurance est signalée.
const insuranceEndWarnMonths = 12;

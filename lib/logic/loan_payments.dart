/// La dernière mensualité d'un crédit retrouvée dans les relevés : un prélèvement proche de la
/// mensualité (assurance comprise) autour du jour d'échéance. Seule la somme et la date servent.
library;

import 'loans.dart';
import 'statement.dart';

/// Ce que disent les relevés de la dernière mensualité échue.
enum LoanPaymentState { seen, missing, unknown }

/// Jours de grâce après le jour d'échéance avant de juger une mensualité.
const loanGraceDays = 3;

/// Écart toléré avec la mensualité calculée, en pour cent (assurance, arrondis).
const loanTolerancePercent = 10;

/// La dernière mensualité échue de [pLoan] à [pNow] : vue quand un débit proche de la mensualité
/// tombe autour de son jour, manquante quand le relevé couvre ce mois sans l'avoir, inconnue quand
/// aucun relevé ne couvre ce mois ou que le crédit n'a pas encore de mensualité échue.
LoanPaymentState loanPaymentState(Loan pLoan, List<StatementLine> pLines, DateTime pNow) {
  final vDay = pLoan.firstPayment.day.clamp(1, 28);
  var vDue = DateTime(pNow.year, pNow.month, vDay);
  if (vDue.add(const Duration(days: loanGraceDays)).isAfter(pNow)) {
    vDue = DateTime(pNow.year, pNow.month - 1, vDay);
  }
  final vFirst = DateTime(pLoan.firstPayment.year, pLoan.firstPayment.month);
  final vMonth = DateTime(vDue.year, vDue.month);
  if (vMonth.isBefore(vFirst) || vMonth.isAfter(pLoan.endMonth)) {
    return LoanPaymentState.unknown;
  }
  final vFrom = vDue.subtract(const Duration(days: 5));
  final vTo = vDue.add(const Duration(days: 9));
  final vAround = [
    for (final vLine in pLines)
      if (!vLine.date.isBefore(vFrom) && vLine.date.isBefore(vTo)) vLine,
  ];
  final vPayment = pLoan.paymentCents;
  final vSlack = vPayment * loanTolerancePercent ~/ 100;
  if (vAround.any((pLine) => pLine.cents < 0 && (-pLine.cents - vPayment).abs() <= vSlack)) {
    return LoanPaymentState.seen;
  }
  final vCovered = pLines.any(
    (pLine) => pLine.date.year == vDue.year && pLine.date.month == vDue.month,
  );

  return vCovered ? LoanPaymentState.missing : LoanPaymentState.unknown;
}

/// Les prélèvements de crédit vus sur les relevés qui ne correspondent à aucun crédit suivi : ils
/// disent qu'un tableau d'amortissement reste à importer. Seuls le libellé et la somme servent.
library;

import 'loan_payments.dart' show loanTolerancePercent;
import 'loans.dart';
import 'statement.dart';

/// Un prélèvement mensuel qui ressemble à une mensualité de crédit, sans crédit suivi en face.
class LoanDebit {
  const LoanDebit({required this.label, required this.monthlyCents, required this.months});

  final String label;
  final int monthlyCents;

  /// Nombre de mois où il a été vu.
  final int months;
}

/// Écart toléré entre deux prélèvements d'un même crédit, en pour cent.
const loanDebitTolerancePercent = 2;

/// Mots d'un libellé de mensualité de crédit, une fois sans accents ni ponctuation.
final _loanWords = RegExp(
  r'\b(?:(?:echeance|remboursement|remb|ech|prelevement|prlv)\s+(?:de\s+)?(?:pret|credit)|pret\s+(?:immo|immobilier|habitat|conso|personnel|travaux|auto)|credit\s+(?:immo|immobilier|conso|auto))\b',
);

/// Prélèvements de crédit vus sur au moins deux mois, de somme quasi constante, qu'aucun des
/// [pLoans] n'explique (mensualité à [loanTolerancePercent] % près), du plus gros au plus petit.
List<LoanDebit> unfollowedLoanDebits(List<StatementLine> pLines, List<Loan> pLoans) {
  final vGroups = <String, List<StatementLine>>{};
  for (final vLine in pLines) {
    final vLabel = normalizeLabel(vLine.label);
    if (vLine.cents >= 0 || !_loanWords.hasMatch(vLabel)) {
      continue;
    }
    final vKey = vLabel.replaceAll(RegExp(r'[0-9]+'), '').replaceAll(RegExp(r' +'), ' ').trim();
    vGroups.putIfAbsent(vKey, () => []).add(vLine);
  }
  final rDebits = <LoanDebit>[];
  for (final vEntry in vGroups.entries) {
    final vAmounts = [for (final vLine in vEntry.value) -vLine.cents]..sort();
    final vMiddle = vAmounts[vAmounts.length ~/ 2];
    final vMonths = {
      for (final vLine in vEntry.value)
        if ((-vLine.cents - vMiddle).abs() <= vMiddle * loanDebitTolerancePercent ~/ 100)
          vLine.date.year * 12 + vLine.date.month,
    };
    final vSlack = vMiddle * loanTolerancePercent ~/ 100;
    final vFollowed = pLoans.any(
      (pLoan) =>
          (pLoan.paymentCents - vMiddle).abs() <= vSlack ||
          (pLoan.paymentCents + pLoan.insuranceCents - vMiddle).abs() <= vSlack,
    );
    if (vMonths.length >= 2 && !vFollowed) {
      rDebits.add(LoanDebit(label: vEntry.key, monthlyCents: vMiddle, months: vMonths.length));
    }
  }
  rDebits.sort((pA, pB) => pB.monthlyCents.compareTo(pA.monthlyCents));

  return rDebits;
}

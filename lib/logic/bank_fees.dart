/// Frais bancaires lus dans les relevés : agios, cotisation de carte, commissions. Seules les
/// sorties rangées en « frais » comptent.
library;

import 'statement.dart';
import 'statement_categories.dart';

/// Ce que les relevés disent des frais : total, nombre de lignes et la plus grosse.
typedef BankFees = ({int totalCents, int count, int biggestCents});

/// Les frais bancaires de [pLines], d'après les familles de [categorize] (avec [pOverrides] choisis
/// par l'utilisateur) ; un crédit (remboursement de frais) n'est pas compté.
BankFees bankFees(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  var rTotal = 0;
  var rCount = 0;
  var rBiggest = 0;
  for (final vLine in pLines) {
    if (vLine.cents >= 0) {
      continue;
    }
    if (categorize(vLine.label, vLine.cents, pOverrides: pOverrides) != StatementCategory.fees) {
      continue;
    }
    rTotal += -vLine.cents;
    rCount++;
    if (-vLine.cents > rBiggest) {
      rBiggest = -vLine.cents;
    }
  }

  return (totalCents: rTotal, count: rCount, biggestCents: rBiggest);
}

/// Ce que les frais bancaires coûtent par an, d'après les mois que couvrent les relevés lus : le
/// total est ramené à douze mois. 0 sans frais ; un seul mois de relevé compte pour un mois.
int bankFeesPerYear(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vFees = bankFees(pLines, pOverrides: pOverrides);
  if (vFees.totalCents == 0) {
    return 0;
  }
  final vDates = pLines.map((pLine) => pLine.date).toList()..sort();
  final vMonths =
      (vDates.last.year * 12 + vDates.last.month) -
      (vDates.first.year * 12 + vDates.first.month) +
      1;

  return (vFees.totalCents * 12 / (vMonths < 1 ? 1 : vMonths)).round();
}

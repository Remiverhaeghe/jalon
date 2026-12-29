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

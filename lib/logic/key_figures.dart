/// Chiffres clés des écrans de bilan, à lire d'un coup d'œil en tuiles : ce que coûtent les
/// éléments, ce que rapportent les logements loués sur une année, ce que disent les relevés.
library;

import 'cost_ranking.dart';
import 'incomplete.dart';
import 'item.dart';
import 'money.dart';
import 'rental.dart';
import 'rental_payments.dart';
import 'statement.dart';
import 'upcoming.dart';

/// Chiffres de l'écran des bilans.
class ReviewFigures {
  const ReviewFigures({
    required this.yearlyCents,
    required this.savedYearlyCents,
    required this.upcoming,
    required this.incomplete,
  });

  /// Coût d'une année de tout ce qui se paie (abonnements et entretien).
  final int yearlyCents;

  /// Ce que les abonnements arrêtés ne coûtent plus, par an.
  final int savedYearlyCents;

  /// Échéances dans les [reviewUpcomingDays] prochains jours.
  final int upcoming;

  /// Éléments auxquels il manque une information utile.
  final int incomplete;
}

/// Jours couverts par la tuile des échéances à venir.
const reviewUpcomingDays = 30;

ReviewFigures reviewFigures(List<JalonItem> pItems, DateTime pNow) => ReviewFigures(
  yearlyCents: costRanking(pItems, pNow).fold(0, (pSum, pRow) => pSum + pRow.yearlyCents),
  savedYearlyCents: savedYearlyCents(pItems),
  upcoming: upcomingWithin(pItems, pNow, reviewUpcomingDays).length,
  incomplete: incompleteItems(pItems).length,
);

/// Chiffres d'une année des logements loués.
class RentalFigures {
  const RentalFigures({required this.rents, required this.expenses, required this.late});

  /// Loyers de l'année, charges non comprises.
  final int rents;

  /// Dépenses payées dans l'année, toutes natures confondues.
  final int expenses;

  /// Mois de loyer en retard, tous baux confondus, jusqu'à aujourd'hui.
  final int late;

  int get balance => rents - expenses;
}

RentalFigures rentalFigures(RentalData pData, int pYear, DateTime pNow) {
  var vRents = 0;
  var vExpenses = 0;
  for (final vUnit in pData.units) {
    vRents += pData.rentOf(vUnit.id, pYear);
    for (final vExpense in pData.expensesOf(vUnit.id, pYear)) {
      vExpenses += vExpense.amountCents;
    }
  }
  var vLate = 0;
  for (final vLease in pData.leases) {
    vLate += lateMonths(vLease, pData.payments, pNow).length;
  }

  return RentalFigures(rents: vRents, expenses: vExpenses, late: vLate);
}

/// Chiffres des relevés de compte : la période couverte, l'argent entré et sorti.
class StatementFigures {
  const StatementFigures({
    required this.first,
    required this.last,
    required this.income,
    required this.spending,
  });

  final DateTime first;
  final DateTime last;

  /// Argent entré, en centimes positifs.
  final int income;

  /// Argent sorti, en centimes positifs.
  final int spending;

  int get balance => income - spending;

  /// Mois couverts, au moins un.
  int get months => (last.year - first.year) * 12 + last.month - first.month + 1;

  /// Dépense moyenne d'un mois couvert.
  int get spendingPerMonth => (spending / months).round();
}

/// Chiffres des lignes [pLines] ; null sans ligne.
StatementFigures? statementFigures(List<StatementLine> pLines) {
  if (pLines.isEmpty) {
    return null;
  }
  var vFirst = pLines.first.date;
  var vLast = pLines.first.date;
  var vIncome = 0;
  var vSpending = 0;
  for (final vLine in pLines) {
    if (vLine.date.isBefore(vFirst)) {
      vFirst = vLine.date;
    }
    if (vLine.date.isAfter(vLast)) {
      vLast = vLine.date;
    }
    if (vLine.cents > 0) {
      vIncome += vLine.cents;
    } else {
      vSpending -= vLine.cents;
    }
  }

  return StatementFigures(first: vFirst, last: vLast, income: vIncome, spending: vSpending);
}

/// Aide à fixer et à suivre les budgets : un plafond proposé d'après les derniers mois, et ce qui
/// reste non dépensé d'un mois sur l'autre (le report).
library;

import 'statement.dart';
import 'statement_categories.dart';
import 'statement_review.dart';

/// Arrondi des plafonds proposés : 10 €.
const budgetStepCents = 1000;

/// Nombre de mois d'avant regardés pour proposer un plafond ou calculer le report.
const budgetLookbackMonths = 3;

/// Dépense de [pCategory] de chacun des mois d'avant [pMonth] qui ont des lignes, les [pMonths]
/// plus récents, du plus récent au plus ancien.
List<int> _spentBefore(
  Iterable<StatementLine> pLines,
  StatementCategory pCategory,
  DateTime pMonth,
  Map<String, StatementCategory> pOverrides,
  int pMonths,
) {
  final vByMonth = <DateTime, List<StatementLine>>{};
  for (final vLine in pLines) {
    final vMonth = monthOf(vLine.date);
    if (vMonth.isBefore(monthOf(pMonth))) {
      vByMonth.putIfAbsent(vMonth, () => []).add(vLine);
    }
  }
  final vMonths = vByMonth.keys.toList()..sort((pA, pB) => pB.compareTo(pA));

  return [
    for (final vMonth in vMonths.take(pMonths))
      spendingByCategory(vByMonth[vMonth]!, pOverrides: pOverrides)[pCategory] ?? 0,
  ];
}

/// Plafond proposé pour [pCategory] : la médiane de la dépense des trois mois d'avant [pMonth],
/// arrondie aux 10 € au-dessus. Null avec moins de deux mois lus ou une médiane sous 10 €.
int? suggestedLimit(
  Iterable<StatementLine> pLines,
  StatementCategory pCategory,
  DateTime pMonth, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vSpent = _spentBefore(pLines, pCategory, pMonth, pOverrides, budgetLookbackMonths);
  if (vSpent.length < 2) {
    return null;
  }
  final vSorted = [...vSpent]..sort();
  final vMedian = vSorted[vSorted.length ~/ 2];
  if (vMedian < budgetStepCents) {
    return null;
  }

  return (vMedian / budgetStepCents).ceil() * budgetStepCents;
}

/// Ce qui n'a pas été dépensé des trois mois d'avant [pMonth] pour chaque famille qui a un plafond :
/// la somme de (plafond - dépense) des mois lus, jamais négative et au plus égale à deux fois le
/// plafond. Les familles sans report n'y figurent pas.
Map<StatementCategory, int> budgetCarry(
  Iterable<StatementLine> pLines,
  Map<StatementCategory, int> pLimits,
  DateTime pMonth, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final rCarry = <StatementCategory, int>{};
  for (final vEntry in pLimits.entries) {
    if (vEntry.value <= 0) {
      continue;
    }
    final vSpent = _spentBefore(pLines, vEntry.key, pMonth, pOverrides, budgetLookbackMonths);
    final vLeft = vSpent.fold(0, (pSum, pOne) => pSum + vEntry.value - pOne);
    final vCapped = vLeft > vEntry.value * 2 ? vEntry.value * 2 : vLeft;
    if (vSpent.isNotEmpty && vCapped > 0) {
      rCarry[vEntry.key] = vCapped;
    }
  }

  return rCarry;
}

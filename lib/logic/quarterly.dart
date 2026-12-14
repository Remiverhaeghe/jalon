import 'statement.dart';
import 'statement_categories.dart';
import 'statement_review.dart';

/// Les trois derniers mois entiers avant [pNow], du plus ancien au plus récent (chaque mois est
/// ramené à son premier jour). Une déclaration faite en octobre couvre juillet à septembre.
List<DateTime> lastQuarterMonths(DateTime pNow) => [
  for (var vBack = 3; vBack >= 1; vBack--) DateTime(pNow.year, pNow.month - vBack),
];

/// Ce qu'un relevé dit des ressources du trimestre à déclarer.
class QuarterSummary {
  const QuarterSummary({required this.months, required this.incomeByMonth, required this.missing});

  final List<DateTime> months;

  /// Entrées d'argent du mois (salaire, allocations, remboursements), en centimes.
  final Map<DateTime, int> incomeByMonth;

  /// Mois du trimestre dont le relevé ne contient aucune ligne : le total n'est pas complet.
  final List<DateTime> missing;

  int get totalCents => incomeByMonth.values.fold(0, (pSum, pValue) => pSum + pValue);

  bool get complete => missing.isEmpty;
}

/// Entrées d'argent des trois derniers mois entiers d'après [pLines]. Seules les entrées rangées
/// dans la famille « revenus » comptent : un virement vers son propre livret n'en est pas un.
QuarterSummary quarterSummary(
  Iterable<StatementLine> pLines,
  DateTime pNow, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vMonths = lastQuarterMonths(pNow);
  final vIncome = {for (final vMonth in vMonths) vMonth: 0};
  final vSeen = <DateTime>{};
  for (final vLine in pLines) {
    final vMonth = monthOf(vLine.date);
    if (!vIncome.containsKey(vMonth)) {
      continue;
    }
    vSeen.add(vMonth);
    if (vLine.cents > 0 &&
        categorize(vLine.label, vLine.cents, pOverrides: pOverrides) == StatementCategory.income) {
      vIncome[vMonth] = vIncome[vMonth]! + vLine.cents;
    }
  }

  return QuarterSummary(
    months: vMonths,
    incomeByMonth: vIncome,
    missing: [
      for (final vMonth in vMonths)
        if (!vSeen.contains(vMonth)) vMonth,
    ],
  );
}

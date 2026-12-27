/// Famille par famille : ce mois face à la moyenne des mois d'avant, pour voir ce qui monte.
library;

import 'statement.dart';
import 'statement_categories.dart';
import 'statement_review.dart';

/// Une famille : dépense du dernier mois, moyenne des mois précédents et écart en pour cent.
class FamilyTrend {
  const FamilyTrend({
    required this.category,
    required this.nowCents,
    required this.averageCents,
    required this.percent,
  });

  final StatementCategory category;
  final int nowCents;

  /// Moyenne par mois des mois lus avant le dernier.
  final int averageCents;

  /// Écart en pour cent face à la moyenne ; null quand la famille n'avait rien avant.
  final int? percent;
}

/// Dépense minimale, en centimes, pour qu'une famille compte : 10 €.
const familyTrendMinCents = 1000;

/// Les familles du dernier mois de [pLines], de la plus grosse à la plus petite ; vide sans au moins
/// un mois avant lui. Épargne, revenus et virements internes sont écartés.
List<FamilyTrend> familyTrends(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vByMonth = <DateTime, List<StatementLine>>{};
  for (final vLine in pLines) {
    vByMonth.putIfAbsent(monthOf(vLine.date), () => []).add(vLine);
  }
  if (vByMonth.length < 2) {
    return const [];
  }
  final vMonths = vByMonth.keys.toList()..sort();
  final vLast = vMonths.last;
  final vBefore = vMonths.sublist(0, vMonths.length - 1);
  Map<StatementCategory, int> spent(DateTime pMonth) => {
    for (final vEntry in spendingByCategory(vByMonth[pMonth]!, pOverrides: pOverrides).entries)
      if (vEntry.key != StatementCategory.savings &&
          vEntry.key != StatementCategory.income &&
          vEntry.key != StatementCategory.transfer)
        vEntry.key: vEntry.value,
  };
  final vNow = spent(vLast);
  final vTotals = <StatementCategory, int>{};
  for (final vMonth in vBefore) {
    for (final vEntry in spent(vMonth).entries) {
      vTotals[vEntry.key] = (vTotals[vEntry.key] ?? 0) + vEntry.value;
    }
  }
  final rTrends = <FamilyTrend>[];
  for (final vEntry in vNow.entries) {
    if (vEntry.value < familyTrendMinCents) {
      continue;
    }
    final vAverage = ((vTotals[vEntry.key] ?? 0) / vBefore.length).round();
    rTrends.add(
      FamilyTrend(
        category: vEntry.key,
        nowCents: vEntry.value,
        averageCents: vAverage,
        percent: vAverage > 0 ? ((vEntry.value - vAverage) * 100 / vAverage).round() : null,
      ),
    );
  }
  rTrends.sort((pA, pB) => pB.nowCents.compareTo(pA.nowCents));

  return rTrends;
}

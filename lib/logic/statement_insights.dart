/// Ce qu'il faut retenir d'un ensemble de relevés : part des revenus gardée, poids des charges qui
/// reviennent, plus grosses dépenses du dernier mois et paiements inhabituels pour leur commerçant.
library;

import 'money.dart';
import 'statement.dart';
import 'statement_categories.dart';
import 'statement_money.dart';
import 'statement_recurring.dart';
import 'statement_review.dart';

/// Un paiement bien plus élevé que les autres du même commerçant.
class UnusualCharge {
  const UnusualCharge({required this.line, required this.usualCents});

  final StatementLine line;

  /// Montant habituel chez ce commerçant (médiane), en centimes positifs.
  final int usualCents;

  int get cents => -line.cents;
}

/// Une famille de dépenses comparée au même mois de l'an dernier.
class YearChange {
  const YearChange({required this.category, required this.nowCents, required this.beforeCents});

  final StatementCategory category;
  final int nowCents;
  final int beforeCents;

  int get deltaCents => nowCents - beforeCents;
}

/// Les familles dont la dépense du mois [pMonth] diffère le plus de celle du même mois un an plus
/// tôt (au moins 10 euros d'écart et un montant l'an dernier), au plus cinq, les plus fortes
/// d'abord.
List<YearChange> yearChanges(
  Iterable<StatementLine> pLines,
  DateTime pMonth, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vByMonth = spendingByMonth(pLines, pOverrides: pOverrides);
  final vNow = vByMonth[DateTime(pMonth.year, pMonth.month)] ?? const {};
  final vBefore = vByMonth[DateTime(pMonth.year - 1, pMonth.month)] ?? const {};
  final vChanges = [
    for (final vEntry in vBefore.entries)
      if (vEntry.key != StatementCategory.income &&
          vEntry.key != StatementCategory.savings &&
          vEntry.value > 0 &&
          ((vNow[vEntry.key] ?? 0) - vEntry.value).abs() >= 1000)
        YearChange(
          category: vEntry.key,
          nowCents: vNow[vEntry.key] ?? 0,
          beforeCents: vEntry.value,
        ),
  ]..sort((pA, pB) => pB.deltaCents.abs().compareTo(pA.deltaCents.abs()));

  return vChanges.take(5).toList();
}

class StatementInsights {
  const StatementInsights({
    required this.month,
    required this.keptPercent,
    required this.averageKeptPercent,
    required this.fixedMonthlyCents,
    required this.fixedPercent,
    required this.biggest,
    required this.unusual,
    this.yearChanges = const [],
  });

  /// Dernier mois couvert par les relevés.
  final DateTime month;

  /// Part des revenus gardée ce mois-là ; négative quand le mois est déficitaire, null sans revenu.
  final int? keptPercent;

  /// Part moyenne gardée sur les mois qui ont des revenus ; null sans revenu.
  final int? averageKeptPercent;

  /// Total par mois des paiements qui reviennent.
  final int fixedMonthlyCents;

  /// Poids de ces paiements dans les revenus mensuels moyens ; null sans revenu.
  final int? fixedPercent;

  /// Les plus grosses dépenses du dernier mois, de la plus grosse à la plus petite.
  final List<StatementLine> biggest;
  final List<UnusualCharge> unusual;

  /// Écarts avec le même mois de l'an dernier, par famille.
  final List<YearChange> yearChanges;

  bool get isEmpty =>
      keptPercent == null &&
      fixedMonthlyCents == 0 &&
      biggest.isEmpty &&
      unusual.isEmpty &&
      yearChanges.isEmpty;
}

int _median(List<int> pValues) {
  final vSorted = [...pValues]..sort();

  return vSorted[vSorted.length ~/ 2];
}

/// Paiements au moins deux fois plus élevés que la médiane de leur commerçant (au moins trois
/// paiements) et de 20 euros de plus ; les plus forts écarts d'abord, au plus cinq.
List<UnusualCharge> unusualCharges(Iterable<StatementLine> pLines) {
  final vByMerchant = <String, List<StatementLine>>{};
  for (final vLine in pLines) {
    if (vLine.cents >= 0) {
      continue;
    }
    final vKey = merchantKey(vLine.label);
    if (vKey.isNotEmpty) {
      vByMerchant.putIfAbsent(vKey, () => []).add(vLine);
    }
  }
  final vFound = <UnusualCharge>[];
  for (final vGroup in vByMerchant.values) {
    if (vGroup.length < 3) {
      continue;
    }
    final vUsual = _median([for (final vLine in vGroup) -vLine.cents]);
    for (final vLine in vGroup) {
      if (-vLine.cents >= 2 * vUsual && -vLine.cents - vUsual >= 2000) {
        vFound.add(UnusualCharge(line: vLine, usualCents: vUsual));
      }
    }
  }
  vFound.sort((pA, pB) => (pB.cents - pB.usualCents).compareTo(pA.cents - pA.usualCents));

  return vFound.take(5).toList();
}

/// Points à retenir de [pLines] ; null sans ligne.
StatementInsights? buildStatementInsights(
  List<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vTable = monthlyTable(pLines, pOverrides: pOverrides);
  if (vTable.isEmpty) {
    return null;
  }
  final vLast = vTable.last;
  final vWithIncome = vTable.where((pRow) => pRow.incomeCents > 0).toList();
  int percent(int pPart, int pTotal) => (pPart * 100 / pTotal).round();
  final vAverageIncome = vWithIncome.isEmpty
      ? 0
      : vWithIncome.fold(0, (pSum, pRow) => pSum + pRow.incomeCents) ~/ vWithIncome.length;
  final vFixed = detectSubscriptions(
    pLines,
    pOverrides: pOverrides,
  ).fold(0, (pSum, pFound) => pSum + perMonthCents(pFound.yearlyCents));
  final vBiggest = [
    for (final vLine in pLines)
      if (vLine.cents < 0 &&
          vLine.date.year == vLast.month.year &&
          vLine.date.month == vLast.month.month)
        vLine,
  ]..sort((pA, pB) => pA.cents.compareTo(pB.cents));

  return StatementInsights(
    month: vLast.month,
    keptPercent: vLast.incomeCents > 0 ? percent(vLast.leftCents, vLast.incomeCents) : null,
    averageKeptPercent: vWithIncome.isEmpty
        ? null
        : percent(
            vWithIncome.fold(0, (pSum, pRow) => pSum + pRow.leftCents),
            vWithIncome.fold(0, (pSum, pRow) => pSum + pRow.incomeCents),
          ),
    fixedMonthlyCents: vFixed,
    fixedPercent: vAverageIncome > 0 && vFixed > 0 ? percent(vFixed, vAverageIncome) : null,
    biggest: vBiggest.take(5).toList(),
    unusual: unusualCharges(pLines),
    yearChanges: yearChanges(pLines, vLast.month, pOverrides: pOverrides),
  );
}

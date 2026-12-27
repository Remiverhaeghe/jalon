/// Où part l'argent : sur une période, les revenus répartis entre les familles de dépenses, ce qui
/// est mis de côté et ce qui reste ; et, pour une famille, ses plus gros commerçants.
library;

import 'statement.dart';
import 'statement_categories.dart';
import 'statement_review.dart';

/// Une part du flux : une famille de dépenses, l'épargne ou ce qui reste.
class FlowSlice {
  const FlowSlice({required this.cents, this.category, this.kind = FlowKind.spending});

  /// Famille de dépenses ; null pour l'épargne et le reste.
  final StatementCategory? category;
  final FlowKind kind;
  final int cents;
}

enum FlowKind { spending, saved, left }

/// Le flux d'une période : les parts, de la plus grosse à la plus petite, et leur total.
class MoneyFlow {
  const MoneyFlow({required this.slices, required this.totalCents, required this.incomeCents});

  final List<FlowSlice> slices;

  /// Total des parts : le plus grand de ce qui est entré et de ce qui est parti.
  final int totalCents;
  final int incomeCents;

  /// Part d'une tranche en pourcentage entier du total.
  int percentOf(FlowSlice pSlice) =>
      totalCents <= 0 ? 0 : (pSlice.cents * 100 / totalCents).round();
}

/// Premier jour de la fenêtre de [pMonths] mois qui finit avec le dernier mois de [pLines].
DateTime? flowStart(Iterable<StatementLine> pLines, int pMonths) {
  DateTime? vLast;
  for (final vLine in pLines) {
    if (vLast == null || vLine.date.isAfter(vLast)) {
      vLast = vLine.date;
    }
  }

  return vLast == null ? null : DateTime(vLast.year, vLast.month - pMonths + 1);
}

List<StatementLine> _window(Iterable<StatementLine> pLines, int pMonths) {
  final vStart = flowStart(pLines, pMonths);

  return [
    for (final vLine in pLines)
      if (vStart != null && !vLine.date.isBefore(vStart)) vLine,
  ];
}

/// Flux des [pMonths] derniers mois de [pLines] (déjà sans les virements entre comptes) ; null sans
/// revenu ni dépense.
MoneyFlow? moneyFlow(
  Iterable<StatementLine> pLines,
  int pMonths, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vLines = _window(pLines, pMonths);
  final vSpent = spendingByCategory(vLines, pOverrides: pOverrides);
  final vSlices = <FlowSlice>[
    for (final vEntry in vSpent.entries)
      if (vEntry.key != StatementCategory.savings &&
          vEntry.key != StatementCategory.income &&
          vEntry.key != StatementCategory.transfer &&
          vEntry.value > 0)
        FlowSlice(category: vEntry.key, cents: vEntry.value),
  ]..sort((pA, pB) => pB.cents.compareTo(pA.cents));
  var vSaved = 0;
  for (final vLine in vLines) {
    if (categorize(vLine.label, vLine.cents, pOverrides: pOverrides) == StatementCategory.savings) {
      vSaved -= vLine.cents;
    }
  }
  final vIncome = incomeCents(vLines, pOverrides: pOverrides);
  final vOut = vSlices.fold(0, (pSum, pSlice) => pSum + pSlice.cents) + (vSaved > 0 ? vSaved : 0);
  if (vIncome == 0 && vOut == 0) {
    return null;
  }
  final vLeft = vIncome - vOut;

  return MoneyFlow(
    slices: [
      ...vSlices,
      if (vSaved > 0) FlowSlice(cents: vSaved, kind: FlowKind.saved),
      if (vLeft > 0) FlowSlice(cents: vLeft, kind: FlowKind.left),
    ],
    totalCents: vIncome > vOut ? vIncome : vOut,
    incomeCents: vIncome,
  );
}

/// Un commerçant d'une famille : libellé d'exemple, total dépensé et nombre de paiements.
class FlowMerchant {
  const FlowMerchant({required this.label, required this.cents, required this.count});

  final String label;
  final int cents;
  final int count;
}

/// Les [pTake] commerçants où la famille [pCategory] a le plus coûté sur les [pMonths] derniers mois.
List<FlowMerchant> topMerchants(
  Iterable<StatementLine> pLines,
  StatementCategory pCategory,
  int pMonths, {
  Map<String, StatementCategory> pOverrides = const {},
  int pTake = 5,
}) {
  final vTotals = <String, int>{};
  final vCounts = <String, int>{};
  final vLabels = <String, String>{};
  for (final vLine in _window(pLines, pMonths)) {
    if (vLine.cents >= 0 ||
        categorize(vLine.label, vLine.cents, pOverrides: pOverrides) != pCategory) {
      continue;
    }
    final vKey = merchantKey(vLine.label).isEmpty ? vLine.label : merchantKey(vLine.label);
    vTotals[vKey] = (vTotals[vKey] ?? 0) - vLine.cents;
    vCounts[vKey] = (vCounts[vKey] ?? 0) + 1;
    vLabels.putIfAbsent(vKey, () => vLine.label);
  }
  final vKeys = vTotals.keys.toList()..sort((pA, pB) => vTotals[pB]!.compareTo(vTotals[pA]!));

  return [
    for (final vKey in vKeys.take(pTake))
      FlowMerchant(label: vLabels[vKey]!, cents: vTotals[vKey]!, count: vCounts[vKey]!),
  ];
}

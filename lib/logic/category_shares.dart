/// Part de chaque famille de dépense, pour la roue des relevés.
library;

import 'statement.dart';
import 'statement_categories.dart';
import 'statement_review.dart';

class CategoryShare {
  const CategoryShare({required this.category, required this.cents, required this.percent});

  final StatementCategory category;
  final int cents;

  /// Part du total, arrondie.
  final int percent;
}

/// Parts des dépenses de [pSpending] (revenus et épargne exclus), la plus grosse d'abord.
List<CategoryShare> categoryShares(Map<StatementCategory, int> pSpending) {
  final vEntries = [
    for (final vEntry in pSpending.entries)
      if (vEntry.value > 0 &&
          vEntry.key != StatementCategory.income &&
          vEntry.key != StatementCategory.savings)
        vEntry,
  ]..sort((pA, pB) => pB.value.compareTo(pA.value));
  final vTotal = vEntries.fold(0, (pSum, pEntry) => pSum + pEntry.value);
  if (vTotal == 0) {
    return const [];
  }

  return [
    for (final vEntry in vEntries)
      CategoryShare(
        category: vEntry.key,
        cents: vEntry.value,
        percent: (vEntry.value * 100 / vTotal).round(),
      ),
  ];
}

/// Dépenses du dernier mois lu de [pLines], par famille.
Map<StatementCategory, int> lastMonthSpending(
  List<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vByMonth = spendingByMonth(pLines, pOverrides: pOverrides);

  return vByMonth.isEmpty ? const {} : vByMonth.values.last;
}

/// Dépenses de toute la période lue de [pLines], par famille.
Map<StatementCategory, int> periodSpending(
  List<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) => spendingByCategory(pLines, pOverrides: pOverrides);

import 'statement_categories.dart';

/// Une famille de dépense sur deux mois : [firstCents] puis [secondCents] ; [delta] est l'écart du
/// second au premier, positif quand on a dépensé plus.
class CategoryDelta {
  const CategoryDelta({
    required this.category,
    required this.firstCents,
    required this.secondCents,
  });

  final StatementCategory category;
  final int firstCents;
  final int secondCents;

  int get delta => secondCents - firstCents;
}

/// Les dépenses par famille de deux mois côte à côte, les plus gros écarts d'abord. Les revenus et
/// l'épargne ne sont pas des dépenses.
List<CategoryDelta> compareMonths(
  Map<StatementCategory, int> pFirst,
  Map<StatementCategory, int> pSecond,
) {
  const vSkipped = {StatementCategory.income, StatementCategory.savings};
  final vAll = {...pFirst.keys, ...pSecond.keys}.where((pOne) => !vSkipped.contains(pOne));

  return [
    for (final vCategory in vAll)
      CategoryDelta(
        category: vCategory,
        firstCents: pFirst[vCategory] ?? 0,
        secondCents: pSecond[vCategory] ?? 0,
      ),
  ]..sort((pA, pB) => pB.delta.abs().compareTo(pA.delta.abs()));
}

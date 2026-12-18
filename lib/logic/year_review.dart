import 'due.dart';
import 'item.dart';
import 'money.dart';

/// Une hausse ou une baisse de prix survenue pendant l'année.
class YearPriceChange {
  const YearPriceChange({required this.name, required this.date, required this.deltaCents});

  final String name;
  final DateTime date;

  /// Écart d'un paiement : positif pour une hausse.
  final int deltaCents;
}

/// Bilan d'une année : ce que coûtent les abonnements, ce qui a été dépensé en entretien et les
/// prix qui ont bougé.
class YearReview {
  const YearReview({
    required this.year,
    required this.subscriptionsYearlyCents,
    required this.upkeepSpentCents,
    required this.upkeepByGroup,
    required this.doneCount,
    required this.priceChanges,
  });

  final int year;

  /// Coût sur une année des abonnements en cours à la date du bilan.
  final int subscriptionsYearlyCents;

  /// Total des passages d'entretien chiffrés de l'année.
  final int upkeepSpentCents;

  /// Dépense d'entretien par groupe (sans groupe : chaîne vide), la plus forte d'abord.
  final Map<String, int> upkeepByGroup;

  /// Nombre de passages d'entretien faits dans l'année, chiffrés ou non.
  final int doneCount;

  /// Changements de prix de l'année, du plus ancien au plus récent.
  final List<YearPriceChange> priceChanges;

  bool get isEmpty =>
      subscriptionsYearlyCents == 0 && doneCount == 0 && priceChanges.isEmpty;
}

/// Bilan de l'année [pYear] d'après les éléments ; [pNow] date le coût des abonnements.
YearReview buildYearReview(Iterable<JalonItem> pItems, int pYear, DateTime pNow) {
  final vByGroup = <String, int>{};
  final vChanges = <YearPriceChange>[];
  var vSpent = 0;
  var vDone = 0;
  for (final vItem in pItems) {
    for (final vEntry in vItem.history) {
      if (vItem.family != DueFamily.upkeep || vEntry.date.year != pYear) {
        continue;
      }
      vDone++;
      final vCost = vEntry.costCents ?? 0;
      vSpent += vCost;
      if (vCost > 0) {
        vByGroup[vItem.group] = (vByGroup[vItem.group] ?? 0) + vCost;
      }
    }
    for (final vChange in vItem.priceChanges) {
      if (vChange.date.year == pYear) {
        vChanges.add(
          YearPriceChange(name: vItem.name, date: vChange.date, deltaCents: vChange.deltaCents),
        );
      }
    }
  }
  vChanges.sort((pA, pB) => pA.date.compareTo(pB.date));
  final vSorted = vByGroup.entries.toList()..sort((pA, pB) => pB.value.compareTo(pA.value));

  return YearReview(
    year: pYear,
    subscriptionsYearlyCents: yearlyCents(pItems, pNow: pNow),
    upkeepSpentCents: vSpent,
    upkeepByGroup: {for (final vEntry in vSorted) vEntry.key: vEntry.value},
    doneCount: vDone,
    priceChanges: vChanges,
  );
}

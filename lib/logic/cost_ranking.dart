import 'item.dart';
import 'money.dart';

/// Un abonnement en cours avec ce qu'il coûte par an.
class CostRow {
  const CostRow({required this.item, required this.yearlyCents});

  final JalonItem item;
  final int yearlyCents;

  /// Part mensuelle, arrondie au centime.
  int get monthlyCents => perMonthCents(yearlyCents);
}

/// Les abonnements en cours et payants, du plus cher au moins cher par an ; les résiliés, les
/// suspendus à la date [pNow] et ceux sans montant ni rythme sont laissés de côté.
List<CostRow> costRanking(Iterable<JalonItem> pItems, DateTime pNow) {
  final rRows = <CostRow>[];
  for (final vItem in pItems) {
    if (vItem.stopped || vItem.isPaused(pNow)) {
      continue;
    }
    final vYearly = subscriptionYearlyCents(vItem);
    if (vYearly > 0) {
      rRows.add(CostRow(item: vItem, yearlyCents: vYearly));
    }
  }
  rRows.sort((pA, pB) => pB.yearlyCents.compareTo(pA.yearlyCents));

  return rRows;
}

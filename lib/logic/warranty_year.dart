/// Les garanties qui se terminent dans une année, pour savoir ce qui sort de garantie et quand
/// agir (réclamer, racheter une extension, faire réparer avant la fin).
library;

import 'agenda.dart';
import 'due.dart';
import 'item.dart';

class WarrantyEnding {
  const WarrantyEnding({required this.item, required this.end, required this.daysLeft});

  final JalonItem item;
  final DateTime end;

  /// Jours restants : négatif quand la garantie est déjà finie.
  final int daysLeft;
}

/// Garanties en cours qui finissent pendant [pYear], de la plus proche à la plus lointaine.
List<WarrantyEnding> warrantiesEndingIn(Iterable<JalonItem> pItems, int pYear, DateTime pNow) {
  final rList = <WarrantyEnding>[];
  for (final vItem in pItems) {
    if (vItem.stopped || vItem.family != DueFamily.warranty) {
      continue;
    }
    final vEnd = warrantyEnd(vItem);
    if (vEnd != null && vEnd.year == pYear) {
      rList.add(WarrantyEnding(item: vItem, end: vEnd, daysLeft: daysUntil(vEnd, pNow)));
    }
  }
  rList.sort((pA, pB) => pA.end.compareTo(pB.end));

  return rList;
}

/// Nombre de garanties qui finissent chaque mois (index 0 = janvier).
List<int> warrantyCountsByMonth(List<WarrantyEnding> pEndings) {
  final rCounts = List<int>.filled(12, 0);
  for (final vEnding in pEndings) {
    rCounts[vEnding.end.month - 1]++;
  }

  return rCounts;
}

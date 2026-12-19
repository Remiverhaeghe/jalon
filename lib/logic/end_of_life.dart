/// Fin de vie des équipements : la date où un appareil acheté arrive au bout de sa durée de vie
/// attendue, et ce qu'il faut en penser aujourd'hui.
library;

import 'agenda.dart';
import 'due.dart';
import 'item.dart';

/// Où en est un équipement par rapport à sa fin de vie.
enum LifeStage { fine, soon, over }

/// Un équipement avec sa fin de vie prévue.
class LifeEntry {
  const LifeEntry({required this.item, required this.end, required this.stage});

  final JalonItem item;
  final DateTime end;
  final LifeStage stage;
}

/// Nombre de jours avant la fin de vie à partir duquel on parle de remplacement : un an.
const lifeSoonDays = 365;

/// Date de fin de vie : l'achat plus la durée de vie attendue ; null sans l'un ou l'autre.
DateTime? endOfLife(JalonItem pItem) {
  final vBought = pItem.purchased;
  final vYears = pItem.lifeYears;
  if (vBought == null || vYears == null || vYears <= 0) {
    return null;
  }

  return addMonths(vBought, vYears * 12);
}

/// Étape de vie d'un équipement à la date [pNow] ; null sans fin de vie connue.
LifeStage? lifeStage(JalonItem pItem, DateTime pNow) {
  final vEnd = endOfLife(pItem);
  if (vEnd == null) {
    return null;
  }
  final vDays = daysUntil(vEnd, pNow);
  if (vDays < 0) {
    return LifeStage.over;
  }

  return vDays <= lifeSoonDays ? LifeStage.soon : LifeStage.fine;
}

/// Équipements en cours à fin de vie connue, du plus proche de sa fin (ou le plus dépassé) au plus
/// lointain.
List<LifeEntry> lifeEntries(Iterable<JalonItem> pItems, DateTime pNow) {
  final rEntries = <LifeEntry>[];
  for (final vItem in pItems) {
    final vEnd = endOfLife(vItem);
    final vStage = lifeStage(vItem, pNow);
    if (vItem.stopped || vEnd == null || vStage == null) {
      continue;
    }
    rEntries.add(LifeEntry(item: vItem, end: vEnd, stage: vStage));
  }
  rEntries.sort((pA, pB) => pA.end.compareTo(pB.end));

  return rEntries;
}

/// Courses de l'entretien : les fournitures des entretiens qui arrivent, pour ne pas découvrir au
/// dernier moment qu'il manque un filtre.
library;

import 'agenda.dart';
import 'due.dart';
import 'item.dart';

/// Fournitures d'un entretien proche.
class ShoppingGroup {
  const ShoppingGroup({required this.item, required this.date, required this.supplies});

  final JalonItem item;

  /// Jour du prochain passage.
  final DateTime date;

  /// Une fourniture par ligne, sans doublon ni ligne vide.
  final List<String> supplies;

  /// Vrai quand le passage est déjà en retard.
  bool isLate(DateTime pNow) => daysUntil(date, pNow) < 0;
}

/// Lignes d'un texte de fournitures : vides et doublons (sans tenir compte de la casse) écartés.
List<String> supplyLines(String pText) {
  final vSeen = <String>{};

  return [
    for (final vRaw in pText.split(RegExp(r'\r?\n')))
      if (vRaw.trim().isNotEmpty && vSeen.add(vRaw.trim().toLowerCase())) vRaw.trim(),
  ];
}

/// Entretiens en cours qui ont des fournitures et passent dans les [pHorizonDays] prochains jours
/// (ou sont en retard), du plus proche au plus lointain.
List<ShoppingGroup> shoppingList(
  Iterable<JalonItem> pItems,
  DateTime pNow, {
  int pHorizonDays = 30,
}) {
  final rGroups = <ShoppingGroup>[];
  final vSeen = <String>{};
  for (final vEvent in dueEvents(pItems, pNow)) {
    final vItem = vEvent.item;
    if (vItem.family != DueFamily.upkeep ||
        vEvent.kind != DueKind.maintenance ||
        daysUntil(vEvent.date, pNow) > pHorizonDays ||
        !vSeen.add(vItem.id)) {
      continue;
    }
    final vLines = supplyLines(vItem.supplies);
    if (vLines.isNotEmpty) {
      rGroups.add(ShoppingGroup(item: vItem, date: vEvent.date, supplies: vLines));
    }
  }

  return rGroups;
}

/// Liste à copier : un titre par entretien, ses fournitures en dessous.
String shoppingText(Iterable<ShoppingGroup> pGroups) => [
  for (final vGroup in pGroups) ...[
    vGroup.item.name,
    for (final vOne in vGroup.supplies) '- $vOne',
  ],
].join('\n');

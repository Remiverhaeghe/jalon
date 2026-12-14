import 'agenda.dart';
import 'due.dart';
import 'item.dart';

/// Vrai quand [pItem] correspond à la famille choisie (toutes quand [pFamily] est nul) et que son
/// nom, sa note ou son groupe contient [pQuery], sans tenir compte des majuscules.
bool matchesFilter(JalonItem pItem, {DueFamily? pFamily, String pQuery = ''}) {
  if (pFamily != null && pItem.family != pFamily) {
    return false;
  }
  final vQuery = pQuery.trim().toLowerCase();

  return vQuery.isEmpty ||
      pItem.name.toLowerCase().contains(vQuery) ||
      pItem.note.toLowerCase().contains(vQuery) ||
      pItem.group.toLowerCase().contains(vQuery);
}

/// Échéances dont l'élément correspond au filtre.
List<DueEvent> filterEvents(Iterable<DueEvent> pEvents, {DueFamily? pFamily, String pQuery = ''}) =>
    [
      for (final vEvent in pEvents)
        if (matchesFilter(vEvent.item, pFamily: pFamily, pQuery: pQuery)) vEvent,
    ];

/// Éléments qui correspondent au filtre.
List<JalonItem> filterItems(Iterable<JalonItem> pItems, {DueFamily? pFamily, String pQuery = ''}) =>
    [
      for (final vItem in pItems)
        if (matchesFilter(vItem, pFamily: pFamily, pQuery: pQuery)) vItem,
    ];

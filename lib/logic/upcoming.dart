import 'agenda.dart';
import 'due.dart';
import 'item.dart';

/// Les échéances qui tombent dans les [pDays] prochains jours, retards compris, de la plus proche à la
/// plus lointaine. Rend une liste vide quand rien n'approche.
List<DueEvent> upcomingWithin(Iterable<JalonItem> pItems, DateTime pNow, int pDays) {
  final rEvents = [
    for (final vEvent in dueEvents(pItems, pNow))
      if (daysUntil(vEvent.date, pNow) <= pDays) vEvent,
  ];
  rEvents.sort((pA, pB) => pA.date.compareTo(pB.date));

  return rEvents;
}

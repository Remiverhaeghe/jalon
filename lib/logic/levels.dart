import 'agenda.dart';
import 'due.dart';

/// Les trois niveaux de l'accueil : ce qui presse, ce qui vient cette semaine, le reste.
enum DueLevel { urgent, week, later }

/// Jusqu'à ce nombre de jours (retard compris), une échéance est urgente.
const urgentLevelDays = 3;

/// Jusqu'à ce nombre de jours, une échéance est de la semaine.
const weekLevelDays = 7;

/// Niveau d'une échéance : en retard ou à [urgentLevelDays] jours au plus, ou fin de préavis proche,
/// c'est urgent ; jusqu'à [weekLevelDays] jours, c'est la semaine ; au-delà, plus tard.
DueLevel levelOf(DueEvent pEvent, DateTime pNow) {
  final vDays = daysUntil(pEvent.date, pNow);
  if (vDays <= urgentLevelDays ||
      (pEvent.kind == DueKind.notice && vDays <= noticeUrgentDays)) {
    return DueLevel.urgent;
  }

  return vDays <= weekLevelDays ? DueLevel.week : DueLevel.later;
}

/// Les échéances de [pEvents] rangées par niveau, chaque niveau gardant l'ordre reçu. Un niveau
/// vide est absent.
Map<DueLevel, List<DueEvent>> groupByLevel(Iterable<DueEvent> pEvents, DateTime pNow) {
  final rGroups = <DueLevel, List<DueEvent>>{};
  for (final vLevel in DueLevel.values) {
    final vInLevel = [
      for (final vEvent in pEvents)
        if (levelOf(vEvent, pNow) == vLevel) vEvent,
    ];
    if (vInLevel.isNotEmpty) {
      rGroups[vLevel] = vInLevel;
    }
  }

  return rGroups;
}

import 'agenda.dart';

/// Un rappel à envoyer à une heure précise.
class PlannedReminder {
  const PlannedReminder({required this.at, required this.event, required this.days});

  /// Moment de la notification, heure locale.
  final DateTime at;

  /// Échéance dont on prévient.
  final DueEvent event;

  /// Nombre de jours restants avant l'échéance à ce moment-là.
  final int days;
}

/// Rappels à poser pour les échéances de [pEvents] : un par délai choisi sur l'élément, à
/// [pHour] heures, ceux déjà passés écartés. Les plus proches d'abord, [pMax] au plus : Android
/// limite le nombre d'alarmes qu'une appli peut programmer.
List<PlannedReminder> plannedReminders(
  Iterable<DueEvent> pEvents,
  DateTime pNow, {
  int pHour = 9,
  int pMax = 60,
}) {
  final rList = <PlannedReminder>[];
  for (final vEvent in pEvents) {
    // L'échéance au kilomètre n'a pas de date : pas de rappel programmé
    if (vEvent.kind == DueKind.mileage) {
      continue;
    }
    for (final vDays in vEvent.item.remindDays.toSet()) {
      final vAt = DateTime(vEvent.date.year, vEvent.date.month, vEvent.date.day - vDays, pHour);
      if (vAt.isAfter(pNow)) {
        rList.add(PlannedReminder(at: vAt, event: vEvent, days: vDays));
      }
    }
  }
  rList.sort((pA, pB) => pA.at.compareTo(pB.at));

  return rList.length > pMax ? rList.sublist(0, pMax) : rList;
}

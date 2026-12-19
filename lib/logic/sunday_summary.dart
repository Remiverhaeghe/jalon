import 'agenda.dart';
import 'due.dart';

/// Le résumé du dimanche : ce qui tombe dans les 30 jours qui suivent.
class SundaySummary {
  const SundaySummary({
    required this.at,
    required this.count,
    this.first,
    this.lateRents = 0,
    this.latePapers = 0,
  });

  /// Moment de la notification, heure locale.
  final DateTime at;

  /// Nombre d'échéances dans la fenêtre.
  final int count;

  /// La plus proche, pour la nommer ; null quand le résumé ne porte que sur des retards.
  final DueEvent? first;

  /// Loyers en retard au moment de la programmation.
  final int lateRents;

  /// Papiers attendus depuis plusieurs mois et toujours absents, au moment de la programmation.
  final int latePapers;

  /// Jours entre le dimanche et la première échéance ; null sans échéance.
  int? get firstDays => first == null ? null : daysUntil(first!.date, at);
}

/// Résumés des [pWeeks] prochains dimanches à [pHour] heures, un par dimanche qui a au moins une
/// échéance datée entre ce jour-là et [pWindowDays] jours plus tard, ou quand des loyers ou des
/// papiers sont en retard. Les échéances au kilomètre,
/// sans date, n'y figurent pas.
List<SundaySummary> sundaySummaries(
  Iterable<DueEvent> pEvents,
  DateTime pNow, {
  int pWeeks = 4,
  int pHour = 18,
  int pWindowDays = 30,
  int pLateRents = 0,
  int pLatePapers = 0,
}) {
  final vDated = [
    for (final vEvent in pEvents)
      if (vEvent.kind != DueKind.mileage) vEvent,
  ]..sort((pA, pB) => pA.date.compareTo(pB.date));
  final rSummaries = <SundaySummary>[];
  var vDay = DateTime(pNow.year, pNow.month, pNow.day);
  while (vDay.weekday != DateTime.sunday) {
    vDay = DateTime(vDay.year, vDay.month, vDay.day + 1);
  }
  for (var vWeek = 0; vWeek < pWeeks; vWeek++) {
    final vAt = DateTime(vDay.year, vDay.month, vDay.day + 7 * vWeek, pHour);
    if (!vAt.isAfter(pNow)) {
      continue;
    }
    final vInside = [
      for (final vEvent in vDated)
        if (daysUntil(vEvent.date, vAt) >= 0 && daysUntil(vEvent.date, vAt) <= pWindowDays) vEvent,
    ];
    if (vInside.isNotEmpty || pLateRents > 0 || pLatePapers > 0) {
      rSummaries.add(
        SundaySummary(
          at: vAt,
          count: vInside.length,
          first: vInside.isEmpty ? null : vInside.first,
          lateRents: pLateRents,
          latePapers: pLatePapers,
        ),
      );
    }
  }

  return rSummaries;
}

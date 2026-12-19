import 'agenda.dart';
import 'due.dart';
import 'end_of_life.dart';
import 'item.dart';

/// Jour sans heure, pour comparer et regrouper des dates.
DateTime dayOf(DateTime pDate) => DateTime(pDate.year, pDate.month, pDate.day);

/// Les jours affichés par un mois : de semaines entières, du lundi au dimanche, qui couvrent le
/// mois de [pMonth].
List<DateTime> monthGrid(DateTime pMonth) {
  final vFirst = DateTime(pMonth.year, pMonth.month);
  final vLast = DateTime(pMonth.year, pMonth.month + 1, 0);
  final vStart = DateTime(vFirst.year, vFirst.month, vFirst.day - (vFirst.weekday - 1));
  final vEnd = DateTime(vLast.year, vLast.month, vLast.day + (7 - vLast.weekday));
  final rDays = <DateTime>[];
  for (
    var vDay = vStart;
    !vDay.isAfter(vEnd);
    vDay = DateTime(vDay.year, vDay.month, vDay.day + 1)
  ) {
    rDays.add(vDay);
  }

  return rDays;
}

/// Toutes les échéances des éléments en cours entre deux jours inclus, dans l'ordre. Un abonnement
/// donne chacun de ses renouvellements (hors suspension) et les dates limites de préavis ; un
/// entretien son prochain passage ; une garantie sa fin. Le retard d'un entretien n'est pas
/// rejoué : il n'apparaît que le jour où il était dû.
List<DueEvent> eventsBetween(Iterable<JalonItem> pItems, DateTime pFrom, DateTime pTo) {
  final vFrom = dayOf(pFrom);
  final vTo = dayOf(pTo);
  final rEvents = <DueEvent>[];

  void add(JalonItem pItem, DueKind pKind, DateTime? pDate) {
    if (pDate != null && !pDate.isBefore(vFrom) && !pDate.isAfter(vTo)) {
      rEvents.add(DueEvent(item: pItem, kind: pKind, date: pDate));
    }
  }

  for (final vItem in pItems) {
    if (vItem.stopped) {
      continue;
    }
    switch (vItem.family) {
      case DueFamily.subscription:
        final vAnchor = vItem.renewal;
        final vPeriod = vItem.period;
        if (vAnchor == null || vPeriod == null) {
          continue;
        }
        final vResume = vItem.pausedUntil == null ? null : dayOf(vItem.pausedUntil!);
        for (var vStep = 0; vStep < 1200; vStep++) {
          final vRenewal = addMonths(vAnchor, vStep * vPeriod.months);
          final vReach = DateTime(vTo.year, vTo.month, vTo.day + (vItem.noticeDays ?? 0));
          if (vRenewal.isAfter(vReach)) {
            break;
          }
          if (vResume != null && vRenewal.isBefore(vResume)) {
            continue;
          }
          add(vItem, DueKind.renewal, vRenewal);
          final vNotice = vItem.noticeDays;
          if (vNotice != null) {
            add(
              vItem,
              DueKind.notice,
              DateTime(vRenewal.year, vRenewal.month, vRenewal.day - vNotice),
            );
          }
        }
      case DueFamily.upkeep:
        add(vItem, DueKind.maintenance, nextMaintenance(vItem));
      case DueFamily.warranty:
        add(vItem, DueKind.expiry, warrantyEnd(vItem));
        add(vItem, DueKind.endOfLife, endOfLife(vItem));
    }
  }
  rEvents.sort((pA, pB) {
    final vByDate = pA.date.compareTo(pB.date);
    if (vByDate != 0) {
      return vByDate;
    }
    final vByKind = pA.kind.index.compareTo(pB.kind.index);

    return vByKind != 0 ? vByKind : pA.item.name.compareTo(pB.item.name);
  });

  return rEvents;
}

/// Regroupe des échéances par jour.
Map<DateTime, List<DueEvent>> groupByDay(Iterable<DueEvent> pEvents) {
  final rGroups = <DateTime, List<DueEvent>>{};
  for (final vEvent in pEvents) {
    rGroups.putIfAbsent(dayOf(vEvent.date), () => []).add(vEvent);
  }

  return rGroups;
}

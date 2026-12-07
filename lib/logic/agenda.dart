import 'due.dart';
import 'item.dart';

/// Ce qui tombe à une date.
enum DueKind { renewal, notice }

/// Une échéance à venir d'un élément.
class DueEvent {
  const DueEvent({required this.item, required this.kind, required this.date});

  final JalonItem item;
  final DueKind kind;

  /// Jour de l'échéance, sans heure.
  final DateTime date;
}

/// Ajoute [pMonths] mois à [pDate] ; le jour est ramené à la fin du mois quand il n'y est pas
/// (31 janvier + 1 mois = 28 février).
DateTime addMonths(DateTime pDate, int pMonths) {
  final vIndex = pDate.year * 12 + (pDate.month - 1) + pMonths;
  final vYear = vIndex ~/ 12;
  final vMonth = vIndex % 12 + 1;
  final vLast = DateTime(vYear, vMonth + 1, 0).day;

  return DateTime(vYear, vMonth, pDate.day > vLast ? vLast : pDate.day);
}

/// Prochain renouvellement d'un abonnement, aujourd'hui compris. Un renouvellement passé se
/// reconduit tout seul au rythme des paiements. Chaque date se compte depuis l'ancre, pas depuis
/// la précédente : un 31 reste un 31 les mois qui l'ont.
DateTime? nextRenewal(JalonItem pItem, DateTime pNow) {
  final vAnchor = pItem.renewal;
  final vPeriod = pItem.period;
  if (vAnchor == null || vPeriod == null) {
    return null;
  }
  var vStep = 0;
  var rDate = vAnchor;
  while (daysUntil(rDate, pNow) < 0) {
    vStep++;
    rDate = addMonths(vAnchor, vStep * vPeriod.months);
  }

  return rDate;
}

/// Échéances à venir des éléments en cours, de la plus proche à la plus lointaine. Un abonnement
/// donne son renouvellement et, s'il a un préavis encore ouvert, la date limite pour résilier.
List<DueEvent> dueEvents(Iterable<JalonItem> pItems, DateTime pNow) {
  final rEvents = <DueEvent>[];
  for (final vItem in pItems) {
    if (vItem.stopped || vItem.family != DueFamily.subscription) {
      continue;
    }
    final vRenewal = nextRenewal(vItem, pNow);
    if (vRenewal == null) {
      continue;
    }
    rEvents.add(DueEvent(item: vItem, kind: DueKind.renewal, date: vRenewal));
    final vNotice = vItem.noticeDays;
    if (vNotice != null) {
      final vLimit = DateTime(vRenewal.year, vRenewal.month, vRenewal.day - vNotice);
      if (daysUntil(vLimit, pNow) >= 0) {
        rEvents.add(DueEvent(item: vItem, kind: DueKind.notice, date: vLimit));
      }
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

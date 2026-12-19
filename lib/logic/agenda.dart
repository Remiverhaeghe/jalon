import 'due.dart';
import 'end_of_life.dart';
import 'item.dart';

/// Ce qui tombe à une date.
/// Renouvellement et préavis d'un abonnement, passage d'un entretien, fin d'une garantie, et
/// kilométrage d'entretien proche, fin de vie prévue d'un équipement, fin d'une promotion.
enum DueKind { renewal, notice, maintenance, expiry, mileage, endOfLife, promoEnd }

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

/// Sous ce nombre de kilomètres restants, l'entretien est signalé.
const kmWarning = 1000;

/// Dernier kilométrage connu d'un entretien : le relevé du compteur, ou le dernier passage noté
/// s'il est plus récent.
int? currentKm(JalonItem pItem) {
  final vReading = pItem.odometerKm;
  final vLast = pItem.lastKm;
  if (vReading == null) {
    return vLast;
  }

  return vLast != null && vLast > vReading ? vLast : vReading;
}

/// Kilomètres restants avant le prochain passage (négatif quand il est dépassé), ou null quand
/// il manque le rythme en kilomètres, un passage avec kilométrage ou un relevé.
int? kmRemaining(JalonItem pItem) {
  final vEvery = pItem.everyKm;
  final vLast = pItem.lastKm;
  final vNow = currentKm(pItem);
  if (vEvery == null || vLast == null || vNow == null) {
    return null;
  }

  return vLast + vEvery - vNow;
}

/// Prochain passage d'un entretien : le dernier passage plus la périodicité. Il peut être déjà
/// passé, et le reste jusqu'à ce qu'on marque l'entretien comme fait.
DateTime? nextMaintenance(JalonItem pItem) {
  final vLast = pItem.lastDone;
  final vEvery = pItem.everyMonths;
  if (vLast == null || vEvery == null) {
    return null;
  }

  return addMonths(vLast, vEvery);
}

/// Dernier jour de la garantie : l'achat plus la durée.
DateTime? warrantyEnd(JalonItem pItem) {
  final vBought = pItem.purchased;
  final vMonths = pItem.warrantyMonths;
  if (vBought == null || vMonths == null) {
    return null;
  }

  return addMonths(vBought, vMonths);
}

/// Échéances à venir des éléments en cours, de la plus proche à la plus lointaine. Un abonnement
/// donne son renouvellement et, s'il a un préavis encore ouvert, la date limite pour résilier. Un
/// entretien en retard reste en tête, avec un écart négatif, jusqu'à ce qu'on le marque fait. Une
/// garantie finie ne donne plus rien.
List<DueEvent> dueEvents(Iterable<JalonItem> pItems, DateTime pNow) {
  final rEvents = <DueEvent>[];
  for (final vItem in pItems) {
    if (vItem.stopped) {
      continue;
    }
    switch (vItem.family) {
      case DueFamily.subscription:
        // Suspendu, un abonnement ne renouvelle qu'à partir du jour de reprise
        final vFrom = vItem.isPaused(pNow) ? vItem.pausedUntil! : pNow;
        final vRenewal = nextRenewal(vItem, vFrom);
        if (vRenewal == null) {
          continue;
        }
        rEvents.add(DueEvent(item: vItem, kind: DueKind.renewal, date: vRenewal));
        // Quand la promotion finit, le prix change : on veut le savoir avant
        final vPromo = vItem.promoUntil;
        if (vPromo != null && vItem.promoNextCents != null && daysUntil(vPromo, pNow) >= 0) {
          rEvents.add(DueEvent(item: vItem, kind: DueKind.promoEnd, date: vPromo));
        }
        final vNotice = vItem.noticeDays;
        if (vNotice != null) {
          final vLimit = DateTime(vRenewal.year, vRenewal.month, vRenewal.day - vNotice);
          if (daysUntil(vLimit, pNow) >= 0) {
            rEvents.add(DueEvent(item: vItem, kind: DueKind.notice, date: vLimit));
          }
        }
      case DueFamily.upkeep:
        final vNext = nextMaintenance(vItem);
        if (vNext != null) {
          rEvents.add(DueEvent(item: vItem, kind: DueKind.maintenance, date: vNext));
        }
        // Le compteur ne se lit pas tout seul : l'échéance au kilomètre vaut pour aujourd'hui
        final vLeft = kmRemaining(vItem);
        if (vLeft != null && vLeft <= kmWarning) {
          rEvents.add(
            DueEvent(
              item: vItem,
              kind: DueKind.mileage,
              date: DateTime(pNow.year, pNow.month, pNow.day),
            ),
          );
        }
      case DueFamily.warranty:
        final vEnd = warrantyEnd(vItem);
        if (vEnd != null && daysUntil(vEnd, pNow) >= 0) {
          rEvents.add(DueEvent(item: vItem, kind: DueKind.expiry, date: vEnd));
        }
        final vLife = endOfLife(vItem);
        if (vLife != null && daysUntil(vLife, pNow) >= 0) {
          rEvents.add(DueEvent(item: vItem, kind: DueKind.endOfLife, date: vLife));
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

/// Un préavis se rapproche en dessous de ce nombre de jours : l'échéance passe en tête de la liste.
const noticeUrgentDays = 7;

/// Échéances rangées pour l'accueil : les fins de préavis dans les [noticeUrgentDays] jours d'abord,
/// parce que c'est la date qui fait perdre de l'argent, puis le reste, chacun par date.
List<DueEvent> prioritizedEvents(List<DueEvent> pEvents, DateTime pNow) {
  bool urgent(DueEvent pEvent) =>
      pEvent.kind == DueKind.notice && daysUntil(pEvent.date, pNow) <= noticeUrgentDays;

  return [...pEvents.where(urgent), ...pEvents.where((pEvent) => !urgent(pEvent))];
}

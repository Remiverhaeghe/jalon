/// Contrats à renégocier : un abonnement dont le prix a monté depuis le début, ou dont la promotion
/// finit bientôt, avec ce qu'on peut récupérer par an en retrouvant l'ancien prix.
library;

import 'due.dart';
import 'item.dart';

/// Une piste de renégociation sur un abonnement.
class RenegotiateLead {
  const RenegotiateLead({
    required this.item,
    required this.riseYearlyCents,
    required this.promoYearlyCents,
  });

  final JalonItem item;

  /// Hausse de prix déjà passée, ramenée à l'année ; 0 sans hausse.
  final int riseYearlyCents;

  /// Hausse à venir quand la promotion finit, ramenée à l'année ; 0 sans promotion proche.
  final int promoYearlyCents;

  int get yearlyCents => riseYearlyCents + promoYearlyCents;
}

/// Gain minimal par an, en centimes, pour qu'une piste compte : 10 €.
const renegotiateMinCents = 1000;

/// Dans combien de jours une fin de promotion compte comme proche.
const renegotiatePromoDays = 90;

/// Les pistes de [pItems] au jour [pNow], de la plus rentable à la moins rentable. Seuls les
/// abonnements actifs avec un montant et un rythme comptent.
List<RenegotiateLead> renegotiateLeads(Iterable<JalonItem> pItems, DateTime pNow) {
  final rLeads = <RenegotiateLead>[];
  for (final vItem in pItems) {
    final vAmount = vItem.amountCents;
    final vPeriod = vItem.period;
    if (vItem.family != DueFamily.subscription ||
        vItem.stopped ||
        vAmount == null ||
        vPeriod == null) {
      continue;
    }
    final vPerYear = 12 ~/ vPeriod.months;
    var vRise = 0;
    if (vItem.priceChanges.isNotEmpty) {
      final vSorted = [...vItem.priceChanges]..sort((pA, pB) => pA.date.compareTo(pB.date));
      final vGap = vAmount - vSorted.first.fromCents;
      vRise = vGap > 0 ? vGap * vPerYear : 0;
    }
    var vPromo = 0;
    final vUntil = vItem.promoUntil;
    final vNext = vItem.promoNextCents;
    if (vUntil != null && vNext != null && vNext > vAmount) {
      final vDays = daysUntil(vUntil, pNow);
      if (vDays >= 0 && vDays <= renegotiatePromoDays) {
        vPromo = (vNext - vAmount) * vPerYear;
      }
    }
    if (vRise + vPromo >= renegotiateMinCents) {
      rLeads.add(RenegotiateLead(item: vItem, riseYearlyCents: vRise, promoYearlyCents: vPromo));
    }
  }
  rLeads.sort((pA, pB) => pB.yearlyCents.compareTo(pA.yearlyCents));

  return rLeads;
}

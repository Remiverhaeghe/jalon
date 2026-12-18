import 'due.dart';
import 'item.dart';

/// Vrai quand l'abonnement a une promotion en cours : une date de fin et le prix d'après.
bool hasPromo(JalonItem pItem) => pItem.promoUntil != null && pItem.promoNextCents != null;

/// Jours restants du tarif promotionnel à la date [pNow] ; null sans promotion. Négatif quand
/// elle est finie.
int? promoDaysLeft(JalonItem pItem, DateTime pNow) =>
    hasPromo(pItem) ? daysUntil(pItem.promoUntil!, pNow) : null;

/// L'abonnement une fois sa promotion finie : le nouveau prix devient le prix courant, noté comme
/// changement de prix au lendemain de la fin ; la promotion s'efface. Null quand elle n'est pas
/// finie, ou qu'il n'y en a pas.
JalonItem? promoApplied(JalonItem pItem, DateTime pNow) {
  final vLeft = promoDaysLeft(pItem, pNow);
  final vFrom = pItem.amountCents;
  if (vLeft == null || vLeft >= 0 || vFrom == null) {
    return null;
  }
  final vUntil = pItem.promoUntil!;
  final vTo = pItem.promoNextCents!;
  final vChanges = vTo == vFrom
      ? pItem.priceChanges
      : [
          ...pItem.priceChanges,
          PriceChange(
            date: DateTime(vUntil.year, vUntil.month, vUntil.day + 1),
            fromCents: vFrom,
            toCents: vTo,
          ),
        ];

  return pItem.copyWith(amountCents: vTo, priceChanges: vChanges, clearPromo: true);
}

/// Abonnements en cours dont la promotion finit dans les [pDays] jours, du plus proche au plus
/// lointain.
List<JalonItem> promoEnding(Iterable<JalonItem> pItems, DateTime pNow, {int pDays = 60}) {
  final rList = <JalonItem>[];
  for (final vItem in pItems) {
    final vLeft = vItem.stopped ? null : promoDaysLeft(vItem, pNow);
    if (vLeft != null && vLeft >= 0 && vLeft <= pDays) {
      rList.add(vItem);
    }
  }
  rList.sort((pA, pB) => pA.promoUntil!.compareTo(pB.promoUntil!));

  return rList;
}

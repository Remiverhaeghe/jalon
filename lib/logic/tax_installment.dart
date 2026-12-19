/// Estimation de l'acompte mensuel du prélèvement à la source sur les loyers : revenu imposable
/// des logements loués de l'année de référence, multiplié par le taux de prélèvement du foyer
/// (indiqué sur l'avis d'impôt et sur impots.gouv.fr), divisé par douze. C'est une estimation :
/// le montant prélevé est celui de l'administration.
library;

import 'rental.dart';
import 'rental_tax.dart';

/// Revenu imposable des logements loués pour [pYear], au régime le plus favorable pour la location
/// vide (micro-foncier ou réel) et au micro-BIC pour le meublé, en centimes. Jamais négatif.
int rentalTaxableBase(RentalData pRental, int pYear) {
  var rBase = 0;
  if (pRental.units.any((pUnit) => pUnit.kind == RentalKind.unfurnished)) {
    final vFoncier = foncierReturn(pRental, pYear);
    final vTaxable = vFoncier.microAllowed && !vFoncier.realIsBetter
        ? vFoncier.microTaxable
        : vFoncier.realTaxable;
    rBase += vTaxable;
  }
  if (pRental.units.any((pUnit) => pUnit.kind == RentalKind.furnished)) {
    final vFurnished = furnishedReturn(pRental, pYear);
    if (vFurnished.microAllowed) {
      rBase += vFurnished.microTaxable;
    }
  }

  return rBase;
}

/// Année de référence : l'année d'avant quand elle a des loyers, sinon l'année courante.
int referenceYear(RentalData pRental, int pYear) {
  final vPrevious = pRental.units.fold<int>(
    0,
    (pSum, pUnit) => pSum + pRental.rentOf(pUnit.id, pYear - 1),
  );

  return vPrevious > 0 ? pYear - 1 : pYear;
}

/// Acompte mensuel estimé en centimes pour une base annuelle [pBaseCents] et un taux en pourcent ;
/// 0 sans base ni taux. Quand les loyers sont partagés avec un conjoint qui a son propre taux,
/// [pSpouseSharePercent] de la base est taxé au taux [pSpouseRate] et le reste au taux [pRatePercent].
int installmentEstimate(
  int pBaseCents,
  double pRatePercent, {
  double pSpouseRate = 0,
  double pSpouseSharePercent = 0,
}) {
  if (pBaseCents <= 0) {
    return 0;
  }
  final vShare = pSpouseSharePercent.clamp(0, 100) / 100;
  final vRate = pRatePercent * (1 - vShare) + pSpouseRate * vShare;
  if (vRate <= 0) {
    return 0;
  }

  return (pBaseCents * vRate / 100 / 12).round();
}

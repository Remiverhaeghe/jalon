/// Taxe foncière d'un logement loué : le montant de l'année, la variation sur l'année précédente et
/// sa part dans les loyers. Une taxe de l'an dernier non encore saisie est signalée.
library;

import 'rental.dart';

class PropertyTaxSummary {
  const PropertyTaxSummary({
    required this.cents,
    required this.previousCents,
    this.change,
    this.rentShare,
  });

  final int cents;
  final int previousCents;

  /// Variation sur l'année précédente en part (0,087 pour +8,7 %) ; null sans les deux montants.
  final double? change;

  /// Part de la taxe dans les loyers de l'année ; null sans loyer ou sans taxe.
  final double? rentShare;

  /// Aucune taxe cette année alors qu'il y en avait une l'an dernier.
  bool get missing => cents == 0 && previousCents > 0;

  /// Rien à dire : ni cette année, ni l'an dernier.
  bool get isEmpty => cents == 0 && previousCents == 0;
}

int _taxOf(RentalData pData, String pUnitId, int pYear) => pData
    .expensesOf(pUnitId, pYear)
    .where((pExpense) => pExpense.kind == RentalExpenseKind.propertyTax)
    .fold(0, (pSum, pExpense) => pSum + pExpense.amountCents);

PropertyTaxSummary propertyTaxOf(RentalData pData, RentalUnit pUnit, int pYear) {
  final vCents = _taxOf(pData, pUnit.id, pYear);
  final vPrevious = _taxOf(pData, pUnit.id, pYear - 1);
  final vRents = pData.rentOf(pUnit.id, pYear);

  return PropertyTaxSummary(
    cents: vCents,
    previousCents: vPrevious,
    change: vCents > 0 && vPrevious > 0 ? (vCents - vPrevious) / vPrevious : null,
    rentShare: vCents > 0 && vRents > 0 ? vCents / vRents : null,
  );
}

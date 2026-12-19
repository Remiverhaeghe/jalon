/// Bilan fiscal d'une année : ce que les logements loués ont rapporté et coûté, ce que les reçus
/// fiscaux font gagner, ce que l'acompte du prélèvement à la source a déjà versé. Ce sont des
/// repères pour préparer la déclaration, pas un calcul d'impôt : l'impôt du foyer dépend de bien
/// d'autres revenus.
library;

import 'rental.dart';
import 'rental_tax.dart';
import 'tax_receipts.dart';

/// Les chiffres clés d'une année, en centimes.
class YearTaxSummary {
  const YearTaxSummary({
    required this.year,
    required this.rents,
    required this.charges,
    required this.taxable,
    required this.microBetter,
    required this.receiptsBenefit,
    required this.installmentPaid,
  });

  final int year;

  /// Loyers bruts encaissés, location vide et meublée réunies.
  final int rents;

  /// Charges déductibles de la location vide au réel (hors intérêts) plus les intérêts.
  final int charges;

  /// Revenu imposable des logements loués, au régime le plus favorable.
  final int taxable;

  /// Le micro-foncier est plus favorable que le réel pour la location vide.
  final bool microBetter;

  /// Réductions et crédits d'impôt estimés des reçus fiscaux.
  final int receiptsBenefit;

  /// Acompte du prélèvement à la source versé sur l'année entière.
  final int installmentPaid;

  /// Rien à dire : ni loyer, ni reçu, ni acompte.
  bool get isEmpty => rents == 0 && receiptsBenefit == 0 && installmentPaid == 0;
}

/// Bilan de [pYear] d'après les logements loués, les reçus et l'acompte mensuel noté.
YearTaxSummary yearTaxSummary(
  RentalData pRental,
  Iterable<TaxReceipt> pReceipts,
  int pInstallmentCents,
  int pYear,
) {
  var vRents = 0;
  for (final vUnit in pRental.units) {
    vRents += pRental.rentOf(vUnit.id, pYear);
  }
  var vCharges = 0;
  var vTaxable = 0;
  var vMicroBetter = false;
  if (pRental.units.any((pUnit) => pUnit.kind == RentalKind.unfurnished)) {
    final vFoncier = foncierReturn(pRental, pYear);
    vCharges = vFoncier.charges + vFoncier.interest;
    vMicroBetter = vFoncier.microAllowed && !vFoncier.realIsBetter;
    vTaxable = vMicroBetter ? vFoncier.microTaxable : vFoncier.realTaxable;
  }
  if (pRental.units.any((pUnit) => pUnit.kind == RentalKind.furnished)) {
    final vFurnished = furnishedReturn(pRental, pYear);
    if (vFurnished.microAllowed) {
      vTaxable += vFurnished.microTaxable;
    }
  }
  final vBenefit = receiptTotals(
    pReceipts,
    pYear,
  ).fold<int>(0, (pSum, pTotal) => pSum + pTotal.benefitCents);

  return YearTaxSummary(
    year: pYear,
    rents: vRents,
    charges: vCharges,
    taxable: vTaxable,
    microBetter: vMicroBetter,
    receiptsBenefit: vBenefit,
    installmentPaid: pInstallmentCents > 0 ? pInstallmentCents * 12 : 0,
  );
}

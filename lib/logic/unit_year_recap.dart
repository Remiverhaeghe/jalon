/// Bilan d'une année par logement loué : loyers encaissés, dépenses payées et solde.
library;

import 'rental.dart';

class UnitYearRecap {
  const UnitYearRecap({
    required this.unit,
    required this.rentsCents,
    required this.expensesCents,
  });

  final RentalUnit unit;
  final int rentsCents;
  final int expensesCents;

  int get netCents => rentsCents - expensesCents;
}

/// Une ligne par logement, dans l'ordre de saisie, pour l'année [pYear] ; les dépenses comptent à
/// leur date de paiement.
List<UnitYearRecap> unitYearRecaps(RentalData pRental, int pYear) => [
  for (final vUnit in pRental.units)
    UnitYearRecap(
      unit: vUnit,
      rentsCents: pRental.rents
          .where((pRent) => pRent.unitId == vUnit.id && pRent.year == pYear)
          .fold(0, (pSum, pRent) => pSum + pRent.cents),
      expensesCents: pRental.expenses
          .where((pOne) => pOne.unitId == vUnit.id && pOne.paidOn.year == pYear)
          .fold(0, (pSum, pOne) => pSum + pOne.amountCents),
    ),
];

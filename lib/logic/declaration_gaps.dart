/// Ce qui manque avant de déclarer : un logement sans loyer saisi pour l'année, ou aucun reçu
/// fiscal cette année alors qu'il y en avait l'an dernier. Une alerte pour y penser, pas un contrôle.
library;

import 'rental.dart';
import 'tax_receipts.dart';

enum DeclarationGap { rentsMissing, receiptsMissing }

/// Les manques de l'année [pYear], dans un ordre fixe ; vide quand tout est saisi.
List<DeclarationGap> declarationGaps(
  RentalData pRental,
  Iterable<TaxReceipt> pReceipts,
  int pYear,
) {
  final vRentsMissing = pRental.units.any(
    (pUnit) => !pRental.rents.any(
      (pRent) => pRent.unitId == pUnit.id && pRent.year == pYear && pRent.cents > 0,
    ),
  );
  final vReceiptsMissing =
      pReceipts.any((pReceipt) => pReceipt.date.year == pYear - 1) &&
      !pReceipts.any((pReceipt) => pReceipt.date.year == pYear);

  return [
    if (vRentsMissing) DeclarationGap.rentsMissing,
    if (vReceiptsMissing) DeclarationGap.receiptsMissing,
  ];
}

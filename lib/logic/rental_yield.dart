/// Rendement d'un logement loué sur une année : brut (loyers sur prix de revient) et net des
/// charges courantes du propriétaire (assurance, taxe foncière, gestion, copropriété, entretien),
/// hors crédit et hors gros travaux qui s'ajoutent au prix ; puis la vacance, les mois sans bail.
library;

import 'rental.dart';
import 'rental_lease.dart';

/// Natures de dépense retirées des loyers pour le rendement net.
const _netCosts = {
  RentalExpenseKind.insurance,
  RentalExpenseKind.propertyTax,
  RentalExpenseKind.management,
  RentalExpenseKind.coproProvision,
  RentalExpenseKind.repair,
  RentalExpenseKind.tenantCharge,
};

class RentalYield {
  const RentalYield({
    required this.rents,
    required this.costs,
    this.gross,
    this.net,
    this.vacantMonths,
  });

  final int rents;
  final int costs;

  /// Rendements en part (0,062 pour 6,2 %) ; null sans prix de revient.
  final double? gross;
  final double? net;

  /// Mois de l'année sans bail ; null quand aucun bail n'est saisi pour le logement.
  final int? vacantMonths;
}

RentalYield unitYield(RentalData pData, RentalUnit pUnit, int pYear) {
  final vRents = pData.rentOf(pUnit.id, pYear);
  final vCosts = pData
      .expensesOf(pUnit.id, pYear)
      .where((pExpense) => _netCosts.contains(pExpense.kind))
      .fold(0, (pSum, pExpense) => pSum + pExpense.amountCents);
  final vLeases = pData.leases.where((pLease) => pLease.unitId == pUnit.id).toList();
  final vCovered = vLeases.fold(0, (pSum, pLease) => pSum + leaseMonths(pLease, pYear));
  final vPrice = pUnit.priceCents;

  return RentalYield(
    rents: vRents,
    costs: vCosts,
    gross: vPrice <= 0 ? null : vRents / vPrice,
    net: vPrice <= 0 ? null : (vRents - vCosts) / vPrice,
    vacantMonths: vLeases.isEmpty ? null : 12 - (vCovered > 12 ? 12 : vCovered),
  );
}

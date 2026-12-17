/// Ce qu'il faut déclarer pour les logements loués, d'après les règles en vigueur pour les revenus
/// de 2025 déclarés en 2026 (impots.gouv.fr, service-public.gouv.fr) : lignes de la 2044 pour la
/// location vide, micro-foncier ou réel, déficit foncier ; partage des dépenses pour le meublé.
/// Ce sont des aides au calcul, pas un conseil fiscal.
library;

import 'rental.dart';

/// Micro-foncier : loyers bruts de l'année au plus 15 000 €, abattement de 30 %.
const microFoncierLimitCents = 1500000;
const microFoncierAllowancePercent = 30;

/// Déficit foncier imputable sur le revenu global, hors intérêts d'emprunt.
const deficitCapCents = 1070000;

/// Plafond porté à 21 400 € par des travaux de rénovation énergétique (sortie des classes E, F, G
/// vers A à D), payés du 1er janvier 2023 au 31 décembre 2027.
const energyDeficitCapCents = 2140000;
const energyDeficitFirstYear = 2023;
const energyDeficitLastYear = 2027;

/// Forfait de la ligne 222 de la 2044, par logement loué.
const flatManagementCents = 2000;

/// Micro-BIC de la location meublée classique : recettes au plus 77 700 €, abattement de 50 %.
const microBicLimitCents = 7770000;
const microBicAllowancePercent = 50;

/// Lignes de la déclaration 2044 et résultat de la location vide pour une année.
class FoncierReturn {
  const FoncierReturn({
    required this.year,
    required this.rents,
    required this.management,
    required this.flatManagement,
    required this.insurance,
    required this.works,
    required this.energyWorks,
    required this.propertyTax,
    required this.coproProvisions,
    required this.interest,
    required this.notDeductible,
  });

  final int year;

  /// Ligne 211 : loyers bruts encaissés.
  final int rents;

  /// Ligne 221 : frais d'administration et de gestion.
  final int management;

  /// Ligne 222 : 20 € par logement loué.
  final int flatManagement;

  /// Ligne 223 : primes d'assurance.
  final int insurance;

  /// Ligne 224 : réparation, entretien et amélioration.
  final int works;

  /// Ligne 224 bis : rénovation énergétique, à ne pas reporter aussi en ligne 224.
  final int energyWorks;

  /// Ligne 227 : taxes foncières.
  final int propertyTax;

  /// Ligne 229 : provisions pour charges de copropriété.
  final int coproProvisions;

  /// Ligne 250 : intérêts d'emprunt.
  final int interest;

  /// Agrandissement, construction et charges du locataire : payés, mais jamais déductibles.
  final int notDeductible;

  /// Ligne 240 : frais et charges, hors intérêts.
  int get charges =>
      management + flatManagement + insurance + works + energyWorks + propertyTax + coproProvisions;

  /// Résultat foncier au réel : positif, c'est un bénéfice imposable ; négatif, un déficit.
  int get result => rents - charges - interest;

  /// Plafond du déficit imputable sur le revenu global : 10 700 €, et jusqu'à 21 400 € pour la
  /// part due à une rénovation énergétique payée de 2023 à 2027.
  int get deficitCap {
    final vEnergyYear = year >= energyDeficitFirstYear && year <= energyDeficitLastYear;
    final vBonus = vEnergyYear ? energyWorks : 0;
    final vCap = deficitCapCents + vBonus;

    return vCap > energyDeficitCapCents ? energyDeficitCapCents : vCap;
  }

  /// Part du déficit due aux charges hors intérêts : les intérêts s'imputent d'abord sur les loyers.
  int get _chargesDeficit {
    final vLeft = rents - interest;

    return vLeft >= 0 ? (charges > vLeft ? charges - vLeft : 0) : charges;
  }

  /// Déficit qui vient en déduction du revenu global (case 4BC de la 2042).
  int get globalDeficit {
    final vDeficit = _chargesDeficit;

    return vDeficit > deficitCap ? deficitCap : vDeficit;
  }

  /// Déficit reportable sur les revenus fonciers des dix années suivantes (case 4BB) : intérêts
  /// non couverts par les loyers et charges au-delà du plafond.
  int get carriedDeficit {
    final vInterest = interest > rents ? interest - rents : 0;

    return vInterest + _chargesDeficit - globalDeficit;
  }

  /// Bénéfice foncier imposable au réel (case 4BA) ; 0 en cas de déficit.
  int get realTaxable => result > 0 ? result : 0;

  /// Le micro-foncier est possible : des loyers, et pas plus de 15 000 € sur l'année.
  bool get microAllowed => rents > 0 && rents <= microFoncierLimitCents;

  /// Revenu imposable au micro-foncier : 70 % des loyers (case 4BE pour les loyers bruts).
  int get microTaxable => rents - (rents * microFoncierAllowancePercent / 100).round();

  /// Effet sur le revenu imposable au réel : le bénéfice, ou le déficit retiré du revenu global.
  int get realEffect => realTaxable - globalDeficit;

  /// Le réel ferait baisser le revenu imposable par rapport au micro-foncier.
  bool get realIsBetter => !microAllowed || realEffect < microTaxable;
}

/// Partage des dépenses d'une location meublée : ce qui se déduit dans l'année au réel, ce qui
/// s'amortit sur plusieurs années (avec un comptable), et ce qui ne compte pas.
class FurnishedReturn {
  const FurnishedReturn({
    required this.year,
    required this.rents,
    required this.deductibleNow,
    required this.toDepreciate,
    required this.notDeductible,
  });

  final int year;
  final int rents;

  /// Entretien, réparation, assurance, taxe foncière, gestion, copropriété, intérêts.
  final int deductibleNow;

  /// Amélioration, rénovation énergétique, agrandissement : immobilisés et amortis au réel.
  final int toDepreciate;

  /// Charges du locataire.
  final int notDeductible;

  bool get microAllowed => rents > 0 && rents <= microBicLimitCents;

  /// Revenu imposable au micro-BIC : la moitié des recettes, sans aucune charge déduite.
  int get microTaxable => rents - (rents * microBicAllowancePercent / 100).round();
}

List<RentalUnit> _unitsOf(RentalData pData, RentalKind pKind) =>
    pData.units.where((pUnit) => pUnit.kind == pKind).toList();

/// Déclaration de la location vide pour [pYear], tous logements vides réunis.
FoncierReturn foncierReturn(RentalData pData, int pYear) {
  final vUnits = _unitsOf(pData, RentalKind.unfurnished);
  final vSums = {for (final vKind in RentalExpenseKind.values) vKind: 0};
  var vRents = 0;
  var vLet = 0;
  for (final vUnit in vUnits) {
    final vRent = pData.rentOf(vUnit.id, pYear);
    vRents += vRent;
    if (vRent > 0) {
      vLet++;
    }
    for (final vExpense in pData.expensesOf(vUnit.id, pYear)) {
      vSums[vExpense.kind] = vSums[vExpense.kind]! + vExpense.amountCents;
    }
  }

  return FoncierReturn(
    year: pYear,
    rents: vRents,
    management: vSums[RentalExpenseKind.management]!,
    flatManagement: vLet * flatManagementCents,
    insurance: vSums[RentalExpenseKind.insurance]!,
    works: vSums[RentalExpenseKind.repair]! + vSums[RentalExpenseKind.improvement]!,
    energyWorks: vSums[RentalExpenseKind.energyRenovation]!,
    propertyTax: vSums[RentalExpenseKind.propertyTax]!,
    coproProvisions: vSums[RentalExpenseKind.coproProvision]!,
    interest: vSums[RentalExpenseKind.loanInterest]!,
    notDeductible:
        vSums[RentalExpenseKind.enlargement]! +
        vSums[RentalExpenseKind.tenantCharge]! +
        vSums[RentalExpenseKind.recoverable]!,
  );
}

/// Partage des dépenses de la location meublée pour [pYear], tous logements meublés réunis.
FurnishedReturn furnishedReturn(RentalData pData, int pYear) {
  var vRents = 0;
  var vNow = 0;
  var vLater = 0;
  var vNever = 0;
  for (final vUnit in _unitsOf(pData, RentalKind.furnished)) {
    vRents += pData.rentOf(vUnit.id, pYear);
    for (final vExpense in pData.expensesOf(vUnit.id, pYear)) {
      switch (vExpense.kind) {
        case RentalExpenseKind.improvement ||
            RentalExpenseKind.energyRenovation ||
            RentalExpenseKind.enlargement:
          vLater += vExpense.amountCents;
        case RentalExpenseKind.tenantCharge || RentalExpenseKind.recoverable:
          vNever += vExpense.amountCents;
        case RentalExpenseKind.repair ||
            RentalExpenseKind.insurance ||
            RentalExpenseKind.propertyTax ||
            RentalExpenseKind.management ||
            RentalExpenseKind.coproProvision ||
            RentalExpenseKind.loanInterest:
          vNow += vExpense.amountCents;
      }
    }
  }

  return FurnishedReturn(
    year: pYear,
    rents: vRents,
    deductibleNow: vNow,
    toDepreciate: vLater,
    notDeductible: vNever,
  );
}

/// Travaux d'un logement payés dans l'année : déductibles et non déductibles, pour sa fiche.
({int deductible, int notDeductible}) unitWorks(RentalData pData, RentalUnit pUnit, int pYear) {
  var vYes = 0;
  var vNo = 0;
  for (final vExpense
      in pData.expensesOf(pUnit.id, pYear).where((pExpense) => pExpense.kind.isWork)) {
    final vCounts = switch (vExpense.kind) {
      RentalExpenseKind.enlargement || RentalExpenseKind.tenantCharge => false,
      // En meublé, l'amélioration s'amortit : elle compte, mais pas en une seule année
      _ => true,
    };
    if (vCounts) {
      vYes += vExpense.amountCents;
    } else {
      vNo += vExpense.amountCents;
    }
  }

  return (deductible: vYes, notDeductible: vNo);
}

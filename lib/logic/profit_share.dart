/// Intéressement et participation : le total d'une année lue sur les bulletins, et ce qui reste
/// après les prélèvements sociaux (CSG et CRDS, 9,7 %) selon qu'on le perçoit ou qu'on le place.
/// Une estimation : le forfait social est payé par l'employeur, et l'impôt dépend de ta situation.
library;

import 'payslips.dart';

/// CSG et CRDS sur l'intéressement et la participation, en pour mille.
const profitShareSocialPermille = 97;

/// Total de l'année [pYear] sur [pSlips].
int profitShareOfYear(List<PayslipFacts> pSlips, int pYear) => pSlips
    .where((pOne) => pOne.period.year == pYear)
    .fold(0, (pSum, pOne) => pSum + pOne.profitShareCents);

class ProfitShareNet {
  const ProfitShareNet({
    required this.grossCents,
    required this.cashedCents,
    required this.placedCents,
  });

  final int grossCents;

  /// Reçu sur le compte, après CSG/CRDS et impôt au taux [pTaxPermille].
  final int cashedCents;

  /// Placé (plan d'épargne) : après CSG/CRDS seulement, sans impôt sur le revenu.
  final int placedCents;
}

/// Net de [pGrossCents] d'intéressement ; null sans montant ou avec un taux hors de 0 à 600.
ProfitShareNet? profitShareNet(int pGrossCents, {int pTaxPermille = 0}) {
  if (pGrossCents <= 0 || pTaxPermille < 0 || pTaxPermille > 600) {
    return null;
  }
  final vAfterSocial = (pGrossCents * (1000 - profitShareSocialPermille) / 1000).round();

  return ProfitShareNet(
    grossCents: pGrossCents,
    cashedCents: (vAfterSocial * (1000 - pTaxPermille) / 1000).round(),
    placedCents: vAfterSocial,
  );
}

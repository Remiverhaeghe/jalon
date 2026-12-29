/// Estimation de l'impôt sur le revenu d'un foyer, barème 2026 (revenus 2025) : quotient familial,
/// plafonnement de son avantage par demi-part et décote. Source : BOFiP BOI-IR-LIQ-20-10 et loi de
/// finances pour 2026. C'est une estimation à partir du revenu net imposable saisi : réductions,
/// crédits d'impôt, quotient des revenus exceptionnels et cas de parent isolé ne sont pas pris en
/// compte ; le montant dû est celui de l'avis d'impôt.
library;

import 'dart:math' as math;

/// Tranches par part : (plafond de la tranche en euros, taux).
const _brackets = <(double, double)>[
  (11600, 0),
  (29579, 0.11),
  (84577, 0.30),
  (181917, 0.41),
  (double.infinity, 0.45),
];

/// Plafond de l'avantage du quotient familial par demi-part supplémentaire, en euros.
const _halfPartCap = 1807.0;

/// Décote : seuil et montant de base pour une personne seule, puis pour un couple.
const _singleThreshold = 1982.0;
const _singleDecote = 897.0;
const _coupleThreshold = 3277.0;
const _coupleDecote = 1483.0;
const _decoteRate = 0.4525;

double _bracketTax(double pPerPart) {
  var rTax = 0.0;
  var vFloor = 0.0;
  for (final (vCeiling, vRate) in _brackets) {
    if (pPerPart > vFloor) {
      rTax += (math.min(pPerPart, vCeiling) - vFloor) * vRate;
    }
    vFloor = vCeiling;
  }

  return rTax;
}

/// Résultat d'une estimation.
class TaxEstimate {
  const TaxEstimate({
    required this.taxCents,
    required this.averageRatePercent,
    required this.marginalRatePercent,
  });

  final int taxCents;

  /// Impôt sur revenu net imposable, en pourcentage.
  final double averageRatePercent;

  /// Taux de la tranche où tombe la dernière part de revenu, en pourcentage.
  final int marginalRatePercent;
}

/// Estime l'impôt de [pIncomeCents] de revenu net imposable pour [pParts] parts (2,5 pour un couple
/// avec un enfant) ; [pCouple] dit si le foyer est un couple (deux parts de base, décote de couple).
TaxEstimate estimateIncomeTax(int pIncomeCents, double pParts, {required bool pCouple}) {
  final vIncome = math.max(0, pIncomeCents) / 100;
  final vBase = pCouple ? 2.0 : 1.0;
  final vParts = math.max(vBase, pParts);
  final vFamily = _bracketTax(vIncome / vParts) * vParts;
  final vNoChild = _bracketTax(vIncome / vBase) * vBase;
  final vExtraHalves = ((vParts - vBase) * 2).round();
  var vTax = vExtraHalves > 0 ? math.max(vFamily, vNoChild - _halfPartCap * vExtraHalves) : vFamily;
  final vThreshold = pCouple ? _coupleThreshold : _singleThreshold;
  if (vTax < vThreshold) {
    final vDecote = (pCouple ? _coupleDecote : _singleDecote) - _decoteRate * vTax;
    vTax = math.max(0, vTax - math.max(0, vDecote));
  }
  final vPerPart = vIncome / vParts;
  var vMarginal = 0;
  var vFloor = 0.0;
  for (final (vCeiling, vRate) in _brackets) {
    if (vPerPart > vFloor) {
      vMarginal = (vRate * 100).round();
    }
    vFloor = vCeiling;
  }

  return TaxEstimate(
    taxCents: (vTax * 100).round(),
    averageRatePercent: vIncome <= 0 ? 0 : vTax / vIncome * 100,
    marginalRatePercent: vMarginal,
  );
}

/// Part du revenu net imposable que peut déduire un versement sur un PER : une approximation du
/// plafond (10 % des revenus professionnels), dont le vrai calcul figure sur l'avis d'impôt.
const perCeilingPercent = 10;

/// Impôt économisé en versant [pPayCents] sur un PER, pour [pIncomeCents] de revenu net imposable :
/// la différence d'impôt avec et sans la déduction, plafonnée à [perCeilingPercent] % du revenu.
int perSavingCents(int pIncomeCents, double pParts, int pPayCents, {required bool pCouple}) {
  if (pPayCents <= 0 || pIncomeCents <= 0) {
    return 0;
  }
  final vDeduction = math.min(pPayCents, pIncomeCents * perCeilingPercent ~/ 100);
  final vBefore = estimateIncomeTax(pIncomeCents, pParts, pCouple: pCouple).taxCents;
  final vAfter = estimateIncomeTax(pIncomeCents - vDeduction, pParts, pCouple: pCouple).taxCents;

  return vBefore - vAfter;
}

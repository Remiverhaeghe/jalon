/// « Et si je vais ailleurs ? » : une offre (brut annuel, nombre de mois, taux d'activité) comparée
/// au salaire d'aujourd'hui ramené à temps plein, avec le net estimé au même rapport que le dernier
/// bulletin et la place par rapport au minimum de la convention. Une estimation : primes, mutuelle,
/// avantages et préavis ne s'y voient pas.
library;

import 'job_overview.dart';

/// Écart en pour mille en dessous duquel une offre compte pour équivalente.
const offerSimilarPermille = 30;

enum OfferVerdict { below, similar, above }

class OfferComparison {
  const OfferComparison({
    required this.monthlyGrossCents,
    required this.fullTimeMonthlyCents,
    required this.currentFullTimeCents,
    required this.diffCents,
    required this.diffPermille,
    required this.verdict,
    this.monthlyNetCents,
    this.aboveMinimum,
    this.totalDiffCents,
    this.leaveDiffDays,
  });

  /// Brut mensuel de l'offre à son taux d'activité.
  final int monthlyGrossCents;

  /// Le même brut ramené à temps plein, et celui d'aujourd'hui.
  final int fullTimeMonthlyCents;
  final int currentFullTimeCents;

  /// Offre moins aujourd'hui, à temps plein, en centimes et en pour mille.
  final int diffCents;
  final int diffPermille;
  final OfferVerdict verdict;

  /// Net mensuel estimé de l'offre ; null sans net lu sur le dernier bulletin.
  final int? monthlyNetCents;

  /// Vrai quand l'offre à temps plein atteint le minimum du niveau actuel ; null hors grille.
  final bool? aboveMinimum;

  /// Écart mensuel net + avantages entre l'offre et aujourd'hui, à temps plein ; null sans net lu.
  final int? totalDiffCents;

  /// Jours de congés par an de l'offre moins ceux d'aujourd'hui ; null si l'un manque.
  final int? leaveDiffDays;
}

/// Taux de prélèvement à la source en pour mille accepté pour le net d'une offre.
const offerMaxTaxPermille = 600;

/// Compare l'offre à [pOverview]. [pMonths] vaut 12 ou 13 ; [pMinimumCents] est le minimum à temps
/// plein du niveau actuel quand on le connaît. Null sans brut, sans offre ou avec des valeurs hors
/// plage.
OfferComparison? compareOffer({
  required JobOverview pOverview,
  required int pAnnualGrossCents,
  int pMonths = 12,
  int pActivityPercent = 100,
  int? pMinimumCents,
  int pBenefitsCents = 0,
  int pCurrentBenefitsCents = 0,
  int? pLeaveDays,
  int? pCurrentLeaveDays,
  int? pTaxPermille,
}) {
  final vGross = pOverview.grossCents;
  if (vGross == null ||
      vGross <= 0 ||
      pAnnualGrossCents <= 0 ||
      (pMonths != 12 && pMonths != 13) ||
      !validActivityPercent(pActivityPercent)) {
    return null;
  }
  final vMonthly = (pAnnualGrossCents / pMonths).round();
  final vFull = (vMonthly * 100 / pActivityPercent).round();
  final vCurrent = pOverview.fullTimeGrossCents ?? vGross;
  final vDiff = vFull - vCurrent;
  final vPermille = (vDiff * 1000 / vCurrent).round();
  final vNet = pOverview.netCents;
  final vBefore = pOverview.netBeforeTaxCents;
  final vTax = pTaxPermille;
  final vWithTax =
      vTax != null && vTax >= 0 && vTax <= offerMaxTaxPermille && vBefore != null && vBefore > 0;
  final vOfferNet = vWithTax
      ? (vBefore * vMonthly / vGross * (1000 - vTax) / 1000).round()
      : (vNet == null ? null : (vNet * vMonthly / vGross).round());
  int? vTotal;
  if (vOfferNet != null && vNet != null) {
    final vOfferNetFull = (vOfferNet * 100 / pActivityPercent).round();
    final vCurrentNetFull = (vNet * vCurrent / vGross).round();
    vTotal = vOfferNetFull + pBenefitsCents - vCurrentNetFull - pCurrentBenefitsCents;
  }

  return OfferComparison(
    monthlyGrossCents: vMonthly,
    fullTimeMonthlyCents: vFull,
    currentFullTimeCents: vCurrent,
    diffCents: vDiff,
    diffPermille: vPermille,
    verdict: vPermille.abs() <= offerSimilarPermille
        ? OfferVerdict.similar
        : (vPermille > 0 ? OfferVerdict.above : OfferVerdict.below),
    monthlyNetCents: vOfferNet,
    aboveMinimum: pMinimumCents == null ? null : vFull >= pMinimumCents,
    totalDiffCents: vTotal,
    leaveDiffDays: pLeaveDays == null || pCurrentLeaveDays == null
        ? null
        : pLeaveDays - pCurrentLeaveDays,
  );
}

/// Le résumé de l'emploi d'une personne, tiré de ses bulletins : salaire au taux d'activité et à
/// temps plein, évolution, primes de l'année, congés, impôt prélevé à la source.
library;

import 'payslips.dart';

/// Taux d'activité en pour cent (80 pour un 80 %), de 10 à 100.
bool validActivityPercent(int pPercent) => pPercent >= 10 && pPercent <= 100;

class JobOverview {
  const JobOverview({
    required this.period,
    required this.activityPercent,
    this.grossCents,
    this.fullTimeGrossCents,
    this.netCents,
    this.taxCents,
    this.taxRatePermille,
    this.grossChangePermille,
    required this.bonusYearCents,
    this.profitShareYearCents = 0,
    this.netBeforeTaxCents,
    this.leaveCurCenti,
    this.leavePrevCenti,
  });

  /// Mois du dernier bulletin.
  final DateTime period;
  final int activityPercent;
  final int? grossCents;

  /// Brut ramené à temps plein ; null à temps plein ou sans brut.
  final int? fullTimeGrossCents;
  final int? netCents;

  /// Impôt prélevé à la source ce mois-là, et sa part du net imposable en pour mille.
  final int? taxCents;
  final int? taxRatePermille;

  /// Évolution du brut depuis un an (le même mois un an avant, sinon le plus ancien bulletin d'au
  /// moins un an), en pour mille ; null sans point de comparaison.
  final int? grossChangePermille;

  /// Total des primes lues sur les bulletins de l'année du dernier bulletin.
  final int bonusYearCents;

  /// Intéressement et participation lus sur les bulletins de l'année du dernier bulletin.
  final int profitShareYearCents;

  /// Net à payer avant impôt du dernier bulletin.
  final int? netBeforeTaxCents;

  /// Soldes de congés en centièmes de jour : période en cours (N) et précédente (N-1).
  final int? leaveCurCenti;
  final int? leavePrevCenti;
}

int _permille(int pPart, int pWhole) => (pPart * 1000 / pWhole).round();

/// Résume [pSlips] (ceux d'une seule personne) ; null sans bulletin. Le taux d'activité écrit sur
/// le dernier bulletin l'emporte sur [pActivityPercent] (réglé à la main) ; hors de 10 à 100, il
/// compte pour 100.
JobOverview? jobOverview(List<PayslipFacts> pSlips, {int pActivityPercent = 100}) {
  if (pSlips.isEmpty) {
    return null;
  }
  final vSlips = [...pSlips]..sort((pA, pB) => pA.period.compareTo(pB.period));
  final vLast = vSlips.last;
  final vActivity = validActivityPercent(vLast.activityPercent ?? pActivityPercent)
      ? (vLast.activityPercent ?? pActivityPercent)
      : 100;
  final vGross = vLast.grossCents;
  final vBefore = vLast.netBeforeTaxCents;
  final vNet = vLast.netCents;
  final vTax = vBefore != null && vNet != null && vBefore >= vNet ? vBefore - vNet : null;
  final vBase = vLast.taxableCents ?? vBefore;
  PayslipFacts? vRef;
  for (final vSlip in vSlips) {
    if (vSlip.grossCents != null &&
        !vSlip.period.isAfter(DateTime(vLast.period.year - 1, vLast.period.month)) &&
        (vRef == null ||
            (vSlip.period.year == vLast.period.year - 1 &&
                vSlip.period.month == vLast.period.month))) {
      vRef = vSlip;
    }
  }
  final vRefGross = vRef?.grossCents;

  return JobOverview(
    period: vLast.period,
    activityPercent: vActivity,
    grossCents: vGross,
    fullTimeGrossCents: vGross != null && vActivity < 100
        ? (vGross * 100 / vActivity).round()
        : null,
    netCents: vNet,
    taxCents: vTax,
    taxRatePermille:
        vLast.withholdingPermille ??
        (vTax != null && vBase != null && vBase > 0 ? _permille(vTax, vBase) : null),
    grossChangePermille: vGross != null && vRefGross != null && vRefGross > 0
        ? _permille(vGross - vRefGross, vRefGross)
        : null,
    bonusYearCents: vSlips
        .where((pOne) => pOne.period.year == vLast.period.year)
        .fold(0, (pSum, pOne) => pSum + pOne.bonusCents),
    profitShareYearCents: vSlips
        .where((pOne) => pOne.period.year == vLast.period.year)
        .fold(0, (pSum, pOne) => pSum + pOne.profitShareCents),
    netBeforeTaxCents: vBefore,
    leaveCurCenti: vLast.leaveCurBalance,
    leavePrevCenti: vLast.leavePrevBalance,
  );
}

/// Ce que donnerait un autre taux d'activité, à brut proportionnel : une estimation, pas un calcul
/// de paie (primes et cotisations ne suivent pas toujours le temps de travail).
class ActivitySimulation {
  const ActivitySimulation({required this.percent, required this.grossCents, this.netCents});

  final int percent;
  final int grossCents;

  /// Net payé estimé, au même rapport net sur brut que le dernier bulletin ; null sans net lu.
  final int? netCents;
}

/// Simule le taux [pPercent] (de 10 à 100) à partir du résumé [pOverview] ; null sans brut ou
/// avec un taux hors de la plage.
ActivitySimulation? simulateActivity(JobOverview pOverview, int pPercent) {
  final vGross = pOverview.grossCents;
  if (vGross == null || !validActivityPercent(pPercent)) {
    return null;
  }
  final vFull = pOverview.fullTimeGrossCents ?? vGross;
  final vNewGross = (vFull * pPercent / 100).round();
  final vNet = pOverview.netCents;

  return ActivitySimulation(
    percent: pPercent,
    grossCents: vNewGross,
    netCents: vNet == null || vGross <= 0 ? null : (vNet * vNewGross / vGross).round(),
  );
}

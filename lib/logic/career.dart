/// L'évolution de carrière lue sur les bulletins et la convention : où l'on en est entre le niveau
/// de la grille et le suivant, depuis quand le salaire n'a pas monté, combien de hausses sur deux
/// ans, l'ancienneté. Ce sont des repères tirés de ses propres bulletins, pas un jugement.
library;

import 'convention_minimum.dart';
import 'payslip_job.dart';
import 'payslips.dart';

/// Une hausse de salaire de base de moins de ce pourcentage n'en est pas une (arrondi de paie).
const raiseThresholdPermille = 5;

class CareerStatus {
  const CareerStatus({
    this.level,
    this.nextLevel,
    this.progressPercent,
    this.gapToNextCents,
    this.lastRaise,
    this.raisesLastTwoYears = 0,
    this.seniorityMonths,
    this.spanMonths = 0,
  });

  final ConventionLevel? level;
  final ConventionLevel? nextLevel;

  /// Où se place le salaire à temps plein entre le minimum du niveau et celui du suivant, de 0 à
  /// 100 ; null sans niveau, sans suivant ou sans brut.
  final int? progressPercent;

  /// Ce qu'il manque au salaire à temps plein pour atteindre le minimum du niveau suivant ; 0 s'il
  /// l'atteint déjà.
  final int? gapToNextCents;

  /// Mois du dernier bulletin dont le salaire de base dépasse celui d'avant ; null sans hausse lue.
  final DateTime? lastRaise;
  final int raisesLastTwoYears;
  final int? seniorityMonths;

  /// Mois couverts par les bulletins lus, du premier au dernier.
  final int spanMonths;

  /// Mois écoulés depuis la dernière hausse au jour [pNow] ; null sans hausse lue.
  int? monthsSinceRaise(DateTime pNow) {
    final vRaise = lastRaise;

    return vRaise == null ? null : (pNow.year - vRaise.year) * 12 + pNow.month - vRaise.month;
  }
}

int _basis(PayslipFacts pSlip) =>
    pSlip.baseCents ?? (pSlip.grossCents == null ? 0 : pSlip.grossCents! - pSlip.bonusCents);

/// Le point de carrière d'une personne ; [pFullTimeGrossCents] est son brut mensuel ramené à temps
/// plein (primes comprises), [pSlips] ses bulletins.
CareerStatus careerStatus({
  required JobFacts? pJob,
  required List<PayslipFacts> pSlips,
  required int? pFullTimeGrossCents,
  required DateTime pNow,
}) {
  final vLevel = pJob == null || !isSyntec(pJob.convention) ? null : syntecLevel(pJob.coefficient);
  final vNext = vLevel == null ? null : nextSyntecLevel(pJob?.coefficient);
  int? vProgress;
  int? vGap;
  if (vLevel != null && vNext != null && pFullTimeGrossCents != null) {
    final vSpan = vNext.minimumCents - vLevel.minimumCents;
    vProgress = ((pFullTimeGrossCents - vLevel.minimumCents) * 100 / vSpan).round().clamp(0, 100);
    vGap = pFullTimeGrossCents >= vNext.minimumCents
        ? 0
        : vNext.minimumCents - pFullTimeGrossCents;
  }
  final vSorted = [
    for (final vSlip in pSlips)
      if (_basis(vSlip) > 0) vSlip,
  ]..sort((pA, pB) => pA.period.compareTo(pB.period));
  DateTime? vLast;
  var vCount = 0;
  final vSince = DateTime(pNow.year - 2, pNow.month);
  for (var vIndex = 1; vIndex < vSorted.length; vIndex++) {
    final vBefore = _basis(vSorted[vIndex - 1]);
    final vNow = _basis(vSorted[vIndex]);
    if ((vNow - vBefore) * 1000 >= vBefore * raiseThresholdPermille) {
      vLast = vSorted[vIndex].period;
      if (vLast.isAfter(vSince)) {
        vCount++;
      }
    }
  }
  final vEntered = pJob?.enteredOn;

  return CareerStatus(
    level: vLevel,
    nextLevel: vNext,
    progressPercent: vProgress,
    gapToNextCents: vGap,
    lastRaise: vLast,
    raisesLastTwoYears: vCount,
    seniorityMonths: vEntered == null || vEntered.isAfter(pNow)
        ? null
        : (pNow.year - vEntered.year) * 12 + pNow.month - vEntered.month,
    spanMonths: vSorted.length < 2
        ? 0
        : (vSorted.last.period.year - vSorted.first.period.year) * 12 +
              vSorted.last.period.month -
              vSorted.first.period.month,
  );
}

/// Ce qui dit qu'il est peut-être temps de regarder ailleurs, tiré de ses propres bulletins.
enum JobSearchSignal { noRaise, noGrowth, levelCeiling }

/// Mois sans hausse à partir desquels le signal sonne, et part du chemin vers le niveau suivant au
/// -delà de laquelle on dit que le plafond du niveau est proche.
const noRaiseMonths = 24;
const ceilingPercent = 90;

/// Les signaux présents : aucune hausse depuis [noRaiseMonths] mois (ou aucune en deux ans de
/// bulletins lus), brut qui n'a pas progressé en un an ([pGrossChangePermille] à 0 ou moins), salaire
/// collé au niveau suivant qui ne vient pas. Zéro signal : rien à signaler ; un seul : à surveiller ;
/// deux ou plus : le bon moment pour regarder.
List<JobSearchSignal> jobSearchSignals(
  CareerStatus pStatus,
  int? pGrossChangePermille,
  DateTime pNow,
) {
  final vAgo = pStatus.monthsSinceRaise(pNow);

  return [
    if ((vAgo != null && vAgo >= noRaiseMonths) ||
        (vAgo == null && pStatus.spanMonths >= noRaiseMonths))
      JobSearchSignal.noRaise,
    if (pGrossChangePermille != null && pGrossChangePermille <= 0) JobSearchSignal.noGrowth,
    if ((pStatus.progressPercent ?? 0) >= ceilingPercent &&
        (pStatus.gapToNextCents ?? 0) > 0)
      JobSearchSignal.levelCeiling,
  ];
}

/// Le salaire a-t-il suivi la grille ? Compare la hausse du minimum de ton niveau entre l'ancienne
/// grille (2023 et 2024) et celle de 2025 à la hausse de ton salaire de base à temps plein entre le
/// dernier bulletin de 2024 et le plus récent. Un repère, pas un calcul de ce qui t'est dû.
library;

import 'convention_minimum.dart';
import 'payslip_job.dart';
import 'payslips.dart';

/// Écart toléré, en pour mille, avant de dire que le salaire est resté derrière la grille.
const gridTolerancePermille = 5;

class GridCatchUp {
  const GridCatchUp({
    required this.gridRisePermille,
    required this.salaryRisePermille,
    required this.behind,
  });

  /// Hausse du minimum de ton niveau d'une grille à l'autre, en pour mille.
  final int gridRisePermille;

  /// Hausse de ton salaire de base à temps plein sur la même période, en pour mille.
  final int salaryRisePermille;

  /// Vrai quand le salaire a monté de moins que la grille, au-delà de la tolérance.
  final bool behind;
}

int? _fullTimeBase(PayslipFacts pSlip, int pActivity) {
  final vGross = pSlip.grossCents;
  final vBase = pSlip.baseCents ?? (vGross == null ? null : vGross - pSlip.bonusCents);
  if (vBase == null || vBase <= 0) {
    return null;
  }
  final vActivity = pSlip.activityPercent ?? pActivity;

  return (vBase * 100 / vActivity).round();
}

/// Le rattrapage de la grille pour [pJob] et les bulletins [pSlips] d'une personne ; null hors
/// Syntec, hors grille, sans bulletin de 2024 (ou d'avant en 2023-2024) ni bulletin plus récent.
GridCatchUp? gridCatchUp({
  required JobFacts? pJob,
  required List<PayslipFacts> pSlips,
  required int pActivityPercent,
}) {
  if (pJob == null || !isSyntec(pJob.convention)) {
    return null;
  }
  final vOld = syntecLevelAt(pJob.coefficient, DateTime(2024, 12));
  final vNew = syntecLevelAt(pJob.coefficient, syntecScaleSince);
  if (vOld == null || vNew == null) {
    return null;
  }
  final vSorted = [...pSlips]..sort((pA, pB) => pA.period.compareTo(pB.period));
  final vBefore = vSorted
      .where(
        (pOne) =>
            !pOne.period.isBefore(syntecOldScaleSince) && pOne.period.isBefore(syntecScaleSince),
      )
      .lastOrNull;
  final vLast = vSorted.where((pOne) => !pOne.period.isBefore(syntecScaleSince)).lastOrNull;
  final vFrom = vBefore == null ? null : _fullTimeBase(vBefore, pActivityPercent);
  final vTo = vLast == null ? null : _fullTimeBase(vLast, pActivityPercent);
  if (vFrom == null || vTo == null) {
    return null;
  }
  final vGrid = ((vNew.minimumCents - vOld.minimumCents) * 1000 / vOld.minimumCents).round();
  final vSalary = ((vTo - vFrom) * 1000 / vFrom).round();

  return GridCatchUp(
    gridRisePermille: vGrid,
    salaryRisePermille: vSalary,
    behind: vSalary < vGrid - gridTolerancePermille,
  );
}

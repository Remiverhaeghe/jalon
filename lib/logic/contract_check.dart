/// Contrôle croisé du contrat de travail, des bulletins et de la grille de la convention : signale
/// les écarts qui valent un coup d'œil (salaire du bulletin sous celui du contrat, contrat sous le
/// minimum de la branche, temps de travail qui ne correspond pas). Des nombres seulement ; un écart
/// se vérifie, il ne se juge pas : le brut d'un bulletin compte des primes.
library;

import 'convention_minimum.dart';
import 'job_overview.dart';
import 'payslip_job.dart';
import 'work_contract.dart';

/// Un écart relevé entre deux sources.
enum ContractGap { salaryBelow, salaryAbove, belowMinimum, hoursDiffer }

/// Durée d'un temps plein, en heures par semaine.
const fullTimeWeeklyHours = 35;

/// Écart toléré entre le salaire du contrat et celui du bulletin, en pour mille.
const salaryTolerancePermille = 20;

/// Écart toléré entre le temps de travail du contrat et celui du bulletin, en points de pourcentage.
const activityTolerancePoints = 5;

/// Part de temps plein d'un contrat de [pHours] heures par semaine, plafonnée à 100.
int contractActivityPercent(int pHours) =>
    pHours >= fullTimeWeeklyHours ? 100 : (pHours * 100 / fullTimeWeeklyHours).round();

/// Salaire mensuel brut du contrat ramené à temps plein.
int contractFullTimeCents(WorkContract pContract) {
  final vMonthly = pContract.monthlyGrossCents!;
  final vHours = pContract.weeklyHours;

  return vHours != null && vHours > 0 && vHours < fullTimeWeeklyHours
      ? (vMonthly * fullTimeWeeklyHours / vHours).round()
      : vMonthly;
}

/// Les écarts entre [pContract], le dernier bulletin résumé dans [pOverview] et la grille de la
/// convention du poste [pJob] ; vide quand tout concorde ou que les sources manquent.
List<ContractGap> contractGaps({
  required WorkContract? pContract,
  required JobOverview? pOverview,
  required JobFacts? pJob,
  required DateTime pNow,
}) {
  if (pContract == null) {
    return const [];
  }
  final rGaps = <ContractGap>[];
  if (pContract.monthlyGrossCents != null && pContract.monthlyGrossCents! > 0) {
    final vContractFull = contractFullTimeCents(pContract);
    final vSlipFull = pOverview?.fullTimeGrossCents ?? pOverview?.grossCents;
    if (vSlipFull != null) {
      final vPermille = ((vSlipFull - vContractFull) * 1000 / vContractFull).round();
      if (vPermille < -salaryTolerancePermille) {
        rGaps.add(ContractGap.salaryBelow);
      } else if (vPermille > salaryTolerancePermille) {
        rGaps.add(ContractGap.salaryAbove);
      }
    }
    final vMinimum = pJob == null ? null : syntecMinimum(pJob, null, pNow);
    if (vMinimum != null && vContractFull < vMinimum.dueCents) {
      rGaps.add(ContractGap.belowMinimum);
    }
  }
  final vHours = pContract.weeklyHours;
  if (vHours != null && vHours > 0 && pOverview != null) {
    final vDiff = (contractActivityPercent(vHours) - pOverview.activityPercent).abs();
    if (vDiff > activityTolerancePoints) {
      rGaps.add(ContractGap.hoursDiffer);
    }
  }

  return rGaps;
}

/// Vrai quand le contrat a assez de chiffres pour être confronté à autre chose.
bool contractCanBeChecked(WorkContract? pContract) =>
    pContract != null && (pContract.monthlyGrossCents != null || pContract.weeklyHours != null);

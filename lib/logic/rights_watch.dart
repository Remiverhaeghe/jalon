/// Ce que les droits Syntec disent de la suite : le prochain palier d'ancienneté, et des congés
/// acquis sous le minimum de la convention.
library;

import 'convention_rights.dart';
import 'paper_reminders.dart';
import 'payslip_job.dart';
import 'payslips.dart';

/// Années d'ancienneté où un droit change : maintien de salaire en maladie (1 an), préavis d'un
/// ETAM (2 ans) et un jour de congé de plus (5, 10, 15, 20 ans).
const rightStepYears = [1, 2, 5, 10, 15, 20];

/// Congés payés minimum de la convention, en centièmes de jour : 25 jours ouvrés.
const minimumLeaveCenti = 2500;

/// Le prochain palier d'ancienneté dans les [pWithinDays] jours, ou null : (années, date).
({int years, DateTime at})? nextRightStep(
  DateTime? pEnteredOn,
  bool pIsManager,
  DateTime pNow, {
  int pWithinDays = 90,
}) {
  if (pEnteredOn == null) {
    return null;
  }
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);
  for (final vYears in rightStepYears) {
    if (vYears == 2 && pIsManager) {
      continue;
    }
    final vAt = DateTime(pEnteredOn.year + vYears, pEnteredOn.month, pEnteredOn.day);
    final vDays = vAt.difference(vToday).inDays;
    if (vDays >= 0 && vDays <= pWithinDays) {
      return (years: vYears, at: vAt);
    }
  }

  return null;
}

/// Vrai quand le bulletin [pLast] montre moins que le minimum de la convention de congés acquis
/// sur la période close, pour un salarié présent depuis deux ans au moins (la période est entière).
bool leaveBelowMinimum(RightsProfile? pProfile, PayslipFacts? pLast) {
  final vAcquired = pLast?.leavePrevAcquired;
  if (pProfile == null || vAcquired == null || vAcquired <= 0) {
    return false;
  }

  return (pProfile.seniorityMonths ?? 0) >= 24 && vAcquired < minimumLeaveCenti;
}

/// Jours avant un palier d'ancienneté où il est rappelé.
const rightStepRemindDays = [7, 0];

/// Rappels du prochain palier d'ancienneté du poste [pJob] dans les soixante jours : sept jours
/// avant puis le jour même, à [pHour] heures. Vide hors Syntec ou sans date d'entrée.
List<PaperReminder> rightStepReminders(JobFacts? pJob, DateTime pNow, {int pHour = 9}) {
  if (pJob == null) {
    return const [];
  }
  final vProfile = syntecProfile(pJob.convention, pJob.coefficient, null);
  final vStep = vProfile == null
      ? null
      : nextRightStep(pJob.enteredOn, vProfile.isManager, pNow, pWithinDays: 60);
  if (vStep == null) {
    return const [];
  }

  return [
    for (final vDays in rightStepRemindDays)
      if (DateTime(vStep.at.year, vStep.at.month, vStep.at.day - vDays, pHour).isAfter(pNow))
        PaperReminder(
          at: DateTime(vStep.at.year, vStep.at.month, vStep.at.day - vDays, pHour),
          kind: PaperReminderKind.rightStep,
          person: '',
          days: vDays,
          years: vStep.years,
        ),
  ];
}

/// Visites médicales obligatoires et bilans bucco-dentaires d'un enfant, d'après le calendrier de
/// service-public.fr (examens obligatoires jusqu'à 6 ans) et le dispositif « M'T dents » (bilan à 3, 6,
/// 9, 12, 15 et 18 ans). Rappels seulement : le carnet de santé fait foi.
library;

import 'child_vaccines.dart';

/// Nature d'un rendez-vous de suivi.
enum CheckupKind { medical, dental }

/// Un rendez-vous : l'âge en mois et en jours, et sa nature.
class CheckupStep {
  const CheckupStep(this.kind, {this.ageMonths = 0, this.ageDays = 0});

  final CheckupKind kind;
  final int ageMonths;
  final int ageDays;
}

/// Examens obligatoires (8 jours, 2e semaine, 1 à 5 mois, 8, 11, 12, 16 et 24 mois, puis un par an de
/// 3 à 5 ans) et bilans dentaires tous les trois ans de 3 à 18 ans.
const checkupSteps = [
  CheckupStep(CheckupKind.medical, ageDays: 8),
  CheckupStep(CheckupKind.medical, ageDays: 14),
  CheckupStep(CheckupKind.medical, ageMonths: 1),
  CheckupStep(CheckupKind.medical, ageMonths: 2),
  CheckupStep(CheckupKind.medical, ageMonths: 3),
  CheckupStep(CheckupKind.medical, ageMonths: 4),
  CheckupStep(CheckupKind.medical, ageMonths: 5),
  CheckupStep(CheckupKind.medical, ageMonths: 8),
  CheckupStep(CheckupKind.medical, ageMonths: 11),
  CheckupStep(CheckupKind.medical, ageMonths: 12),
  CheckupStep(CheckupKind.medical, ageMonths: 16),
  CheckupStep(CheckupKind.medical, ageMonths: 24),
  CheckupStep(CheckupKind.dental, ageMonths: 36),
  CheckupStep(CheckupKind.medical, ageMonths: 36),
  CheckupStep(CheckupKind.medical, ageMonths: 48),
  CheckupStep(CheckupKind.medical, ageMonths: 60),
  CheckupStep(CheckupKind.dental, ageMonths: 72),
  CheckupStep(CheckupKind.dental, ageMonths: 108),
  CheckupStep(CheckupKind.dental, ageMonths: 144),
  CheckupStep(CheckupKind.dental, ageMonths: 180),
  CheckupStep(CheckupKind.dental, ageMonths: 216),
];

/// Jour d'un rendez-vous de suivi.
DateTime checkupDue(DateTime pBirth, CheckupStep pStep) {
  final vBase = vaccineDue(pBirth, pStep.ageMonths);

  return DateTime(vBase.year, vBase.month, vBase.day + pStep.ageDays);
}

/// Rendez-vous à proposer : ceux dont le jour n'est pas passé depuis plus de [pGraceDays] jours.
List<CheckupStep> plannedCheckups(DateTime pBirth, DateTime pNow, {int pGraceDays = 60}) {
  final vLimit = DateTime(pNow.year, pNow.month, pNow.day - pGraceDays);

  return [
    for (final vStep in checkupSteps)
      if (!checkupDue(pBirth, vStep).isBefore(vLimit)) vStep,
  ];
}

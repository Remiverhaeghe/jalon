/// Calendrier vaccinal d'un enfant : les rendez-vous à prendre selon sa date de naissance, d'après le
/// calendrier des vaccinations de l'Assurance maladie et du ministère de la Santé (nourrissons nés
/// depuis 2023). Ce sont des rappels : le carnet de santé et le médecin font foi.
library;

/// Un vaccin, nommé ici et traduit à l'affichage.
enum Vaccine { hexavalent, pneumococcus, menB, menAcwy, mmr, dtcp, dtcpBooster, hpv }

/// Un rendez-vous de vaccination : l'âge en mois et ce qu'on y fait.
class VaccineStep {
  const VaccineStep(this.ageMonths, this.vaccines);

  final int ageMonths;
  final List<Vaccine> vaccines;
}

/// Étapes du calendrier, de la plus jeune à la plus âgée. Rappels à 11 et 12 mois, ROR en deux
/// doses (12 et 16 mois), rappel DTCaP à 6 ans, rappel dTcaP et papillomavirus à 11 ans.
const vaccineSteps = [
  VaccineStep(2, [Vaccine.hexavalent, Vaccine.pneumococcus]),
  VaccineStep(3, [Vaccine.menB]),
  VaccineStep(4, [Vaccine.hexavalent, Vaccine.pneumococcus]),
  VaccineStep(5, [Vaccine.menB]),
  VaccineStep(6, [Vaccine.menAcwy]),
  VaccineStep(11, [Vaccine.hexavalent, Vaccine.pneumococcus]),
  VaccineStep(12, [Vaccine.mmr, Vaccine.menB, Vaccine.menAcwy]),
  VaccineStep(16, [Vaccine.mmr]),
  VaccineStep(72, [Vaccine.dtcp]),
  VaccineStep(132, [Vaccine.dtcpBooster, Vaccine.hpv]),
];

/// Jour d'une étape : la naissance plus [pAgeMonths] mois, le jour du mois ramené au dernier jour
/// d'un mois plus court (31 janvier + 1 mois = 28 février).
DateTime vaccineDue(DateTime pBirth, int pAgeMonths) {
  final vMonthIndex = pBirth.month - 1 + pAgeMonths;
  final vYear = pBirth.year + vMonthIndex ~/ 12;
  final vMonth = vMonthIndex % 12 + 1;
  final vLastDay = DateTime(vYear, vMonth + 1, 0).day;

  return DateTime(vYear, vMonth, pBirth.day > vLastDay ? vLastDay : pBirth.day);
}

/// Étapes à proposer : celles dont le jour n'est pas passé depuis plus de [pGraceDays] jours. Les plus
/// anciennes sont réputées faites, pour ne pas noyer un enfant de cinq ans sous ses vaccins de bébé.
List<VaccineStep> plannedVaccineSteps(DateTime pBirth, DateTime pNow, {int pGraceDays = 60}) {
  final vLimit = DateTime(pNow.year, pNow.month, pNow.day - pGraceDays);

  return [
    for (final vStep in vaccineSteps)
      if (!vaccineDue(pBirth, vStep.ageMonths).isBefore(vLimit)) vStep,
  ];
}

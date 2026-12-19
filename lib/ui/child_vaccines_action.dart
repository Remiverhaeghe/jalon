import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/child_vaccines.dart';
import '../logic/papers.dart';
import '../logic/profiles.dart';
import '../state/papers_controller.dart';

String vaccineName(AppLocalizations pTexts, Vaccine pVaccine) => switch (pVaccine) {
  Vaccine.hexavalent => pTexts.vaccineHexavalent,
  Vaccine.pneumococcus => pTexts.vaccinePneumococcus,
  Vaccine.menB => pTexts.vaccineMenB,
  Vaccine.menAcwy => pTexts.vaccineMenAcwy,
  Vaccine.mmr => pTexts.vaccineMmr,
  Vaccine.dtcp => pTexts.vaccineDtcp,
  Vaccine.dtcpBooster => pTexts.vaccineDtcpBooster,
  Vaccine.hpv => pTexts.vaccineHpv,
};

/// Âge d'une étape : en mois jusqu'à deux ans, en années ensuite.
String vaccineAge(AppLocalizations pTexts, int pMonths) =>
    pMonths < 24 ? pTexts.vaccineAgeMonths(pMonths) : pTexts.vaccineAgeYears(pMonths ~/ 12);

/// Titre de la démarche d'une étape ; sert aussi à ne pas la créer deux fois.
String vaccineTitle(AppLocalizations pTexts, VaccineStep pStep) => pTexts.vaccineStepTitle(
  vaccineAge(pTexts, pStep.ageMonths),
  pStep.vaccines.map((pVaccine) => vaccineName(pTexts, pVaccine)).join(', '),
);

/// Range le calendrier vaccinal de [pChild] dans son dossier de papiers (créé au besoin) : un
/// rendez-vous par étape à venir, sans doublon. Rend le nombre de rendez-vous ajoutés.
Future<int> addVaccineSchedule(
  AppLocalizations pTexts,
  PapersController pPapers,
  Profile pChild,
) async {
  final vBirth = pChild.birthDate;
  if (vBirth == null) {
    return 0;
  }
  var vFolder = pPapers.folders.where((pFolder) => pFolder.ownerId == pChild.id).firstOrNull;
  final vSteps = plannedVaccineSteps(vBirth, pPapers.now);
  if (vFolder == null) {
    if (vSteps.isEmpty) {
      return 0;
    }
    vFolder = await pPapers.addFolder(pChild.name, pOwnerId: pChild.id);
  }
  final vKnown = {
    for (final vTodo in pPapers.data.todos)
      if (vTodo.folderId == vFolder.id) vTodo.title,
  };
  var vAdded = 0;
  for (final vStep in vSteps) {
    final vTitle = vaccineTitle(pTexts, vStep);
    if (vKnown.contains(vTitle)) {
      continue;
    }
    await pPapers.addTodo(
      vFolder.id,
      TodoKind.appointment,
      vTitle,
      pDue: vaccineDue(vBirth, vStep.ageMonths),
    );
    vAdded++;
  }

  return vAdded;
}

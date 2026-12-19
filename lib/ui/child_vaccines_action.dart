import '../l10n/gen/app_localizations.dart';
import '../logic/child_checkups.dart';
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

/// Âge d'un rendez-vous de suivi : en jours pour un nouveau-né, puis en mois ou en années.
String checkupAge(AppLocalizations pTexts, CheckupStep pStep) {
  if (pStep.ageMonths == 0) {
    return pTexts.checkupAgeDays(pStep.ageDays);
  }

  return vaccineAge(pTexts, pStep.ageMonths);
}

String checkupTitle(AppLocalizations pTexts, CheckupStep pStep) => switch (pStep.kind) {
  CheckupKind.medical => pTexts.checkupMedicalTitle(checkupAge(pTexts, pStep)),
  CheckupKind.dental => pTexts.checkupDentalTitle(checkupAge(pTexts, pStep)),
};

/// Dossier de papiers de [pChild] : celui qui lui appartient, ou un dossier neuf à son nom.
Future<PaperFolder> _folderOf(PapersController pPapers, Profile pChild) async =>
    pPapers.folders.where((pFolder) => pFolder.ownerId == pChild.id).firstOrNull ??
    await pPapers.addFolder(pChild.name, pOwnerId: pChild.id);

/// Range des rendez-vous (titre, jour) dans le dossier de [pChild], créé au besoin, sans doublon de
/// titre. Rend le nombre de rendez-vous ajoutés ; sans rendez-vous, aucun dossier n'est créé.
Future<int> _addAppointments(
  PapersController pPapers,
  Profile pChild,
  List<(String, DateTime)> pAppointments,
) async {
  if (pAppointments.isEmpty) {
    return 0;
  }
  final vFolder = await _folderOf(pPapers, pChild);
  final vKnown = {
    for (final vTodo in pPapers.data.todos)
      if (vTodo.folderId == vFolder.id) vTodo.title,
  };
  var vAdded = 0;
  for (final (vTitle, vDue) in pAppointments) {
    if (vKnown.contains(vTitle)) {
      continue;
    }
    await pPapers.addTodo(vFolder.id, TodoKind.appointment, vTitle, pDue: vDue);
    vAdded++;
  }

  return vAdded;
}

/// Range le calendrier vaccinal de [pChild] dans son dossier : un rendez-vous par étape à venir.
Future<int> addVaccineSchedule(
  AppLocalizations pTexts,
  PapersController pPapers,
  Profile pChild,
) async {
  final vBirth = pChild.birthDate;
  if (vBirth == null) {
    return 0;
  }

  return _addAppointments(pPapers, pChild, [
    for (final vStep in plannedVaccineSteps(vBirth, pPapers.now))
      (vaccineTitle(pTexts, vStep), vaccineDue(vBirth, vStep.ageMonths)),
  ]);
}

/// Range les visites obligatoires et les bilans dentaires de [pChild] dans son dossier.
Future<int> addCheckupSchedule(
  AppLocalizations pTexts,
  PapersController pPapers,
  Profile pChild,
) async {
  final vBirth = pChild.birthDate;
  if (vBirth == null) {
    return 0;
  }

  return _addAppointments(pPapers, pChild, [
    for (final vStep in plannedCheckups(vBirth, pPapers.now))
      (checkupTitle(pTexts, vStep), checkupDue(vBirth, vStep)),
  ]);
}

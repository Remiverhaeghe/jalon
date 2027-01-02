import '../l10n/gen/app_localizations.dart';
import '../logic/child_checkups.dart';
import '../logic/child_prescriptions.dart';
import '../logic/child_tasks.dart';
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

/// Range des démarches (titre, nature, jour) dans le dossier de [pChild], créé au besoin, sans doublon
/// de titre. Rend le nombre de démarches ajoutées ; sans démarche, aucun dossier n'est créé.
Future<int> _addTodos(
  PapersController pPapers,
  Profile pChild,
  List<(String, TodoKind, DateTime?)> pTodos,
) async {
  if (pTodos.isEmpty) {
    return 0;
  }
  final vFolder = await _folderOf(pPapers, pChild);
  final vKnown = {
    for (final vTodo in pPapers.data.todos)
      if (vTodo.folderId == vFolder.id) vTodo.title,
  };
  var vAdded = 0;
  for (final (vTitle, vKind, vDue) in pTodos) {
    if (vKnown.contains(vTitle)) {
      continue;
    }
    await pPapers.addTodo(vFolder.id, vKind, vTitle, pDue: vDue);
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

  return _addTodos(pPapers, pChild, [
    for (final vStep in plannedVaccineSteps(vBirth, pPapers.now))
      (vaccineTitle(pTexts, vStep), TodoKind.appointment, vaccineDue(vBirth, vStep.ageMonths)),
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

  return _addTodos(pPapers, pChild, [
    for (final vStep in plannedCheckups(vBirth, pPapers.now))
      (checkupTitle(pTexts, vStep), TodoKind.appointment, checkupDue(vBirth, vStep)),
  ]);
}

String childTaskTitle(AppLocalizations pTexts, ChildTask pTask) => switch (pTask) {
  ChildTask.birthDeclaration => pTexts.childTaskBirth,
  ChildTask.familyBenefits => pTexts.childTaskBenefits,
  ChildTask.healthInsurance => pTexts.childTaskInsurance,
  ChildTask.childcare => pTexts.childTaskChildcare,
  ChildTask.schoolEnrolment => pTexts.childTaskEnrolment,
  ChildTask.idCard => pTexts.childTaskIdCard,
  ChildTask.schoolInsurance => pTexts.childTaskSchoolInsurance,
  ChildTask.sportCertificate => pTexts.childTaskSport,
};

/// Range les démarches de l'âge de [pChild] dans son dossier.
Future<int> addChildTasks(AppLocalizations pTexts, PapersController pPapers, Profile pChild) async {
  final vBirth = pChild.birthDate;
  if (vBirth == null) {
    return 0;
  }

  return _addTodos(pPapers, pChild, [
    for (final vPlanned in plannedChildTasks(vBirth, pPapers.now))
      (childTaskTitle(pTexts, vPlanned.task), TodoKind.ask, vPlanned.due),
  ]);
}

/// Range dans le dossier de [pChild] les rappels d'une ordonnance établie le [pStart] (aujourd'hui
/// par défaut) pour [pMonths] mois, renouvelable [pRenewals] fois : un rappel par période, et pour
/// la dernière, celui de revoir le médecin. Rend le nombre de rappels ajoutés, 0 s'ils y sont déjà.
Future<int> addPrescriptionReminder(
  AppLocalizations pTexts,
  PapersController pPapers,
  Profile pChild,
  String pLabel,
  int pMonths, {
  int pRenewals = 0,
  DateTime? pStart,
}) {
  final vLabel = pLabel.trim();

  return _addTodos(pPapers, pChild, [
    for (final vStep in prescriptionSteps(pStart ?? pPapers.now, pMonths, pRenewals, pPapers.now))
      (
        pRenewals > 0 && vStep.last
            ? pTexts.prescriptionDoctor(vLabel, prescriptionStamp(vStep.end))
            : pTexts.prescriptionTitle(vLabel, prescriptionStamp(vStep.end)),
        TodoKind.appointment,
        vStep.reminder,
      ),
  ]);
}

/// Range une démarche datée dans le dossier de [pPerson], sans doublon de titre. Vrai si elle a
/// été ajoutée.
Future<bool> addDatedTodo(
  PapersController pPapers,
  Profile pPerson,
  String pTitle,
  DateTime pDue,
) async => await _addTodos(pPapers, pPerson, [(pTitle, TodoKind.appointment, pDue)]) > 0;

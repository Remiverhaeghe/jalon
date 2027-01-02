import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/procedures.dart';
import '../logic/profiles.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/proof_store.dart';
import 'child_vaccines_action.dart';
import 'paper_text.dart';
import 'prescription_dialog.dart';
import 'profile_picker.dart';

/// Choisit une démarche type et crée son dossier avec ses étapes.
Future<void> newProcedure(BuildContext pContext, PapersController pPapers) async {
  final vTexts = AppLocalizations.of(pContext);
  final vId = await showDialog<ProcedureId>(
    context: pContext,
    builder: (pDialog) => SimpleDialog(
      title: Text(vTexts.procTitle),
      children: [
        for (final vProcedure in ProcedureId.values)
          SimpleDialogOption(
            key: Key('procedure-${vProcedure.name}'),
            onPressed: () => Navigator.pop(pDialog, vProcedure),
            child: Text(procedureName(vTexts, vProcedure)),
          ),
      ],
    ),
  );
  if (vId == null) {
    return;
  }
  final vFolder = await pPapers.addFolder(procedureName(vTexts, vId));
  for (final vStep in procedureSteps[vId]!) {
    await pPapers.addTodo(vFolder.id, vStep.kind, procedureStepLabel(vTexts, vStep.key));
  }
}

/// Demande l'ordonnance (renouvellements, photo) et en fait un rappel pour [pPerson].
Future<void> askPrescriptionFor(
  BuildContext pContext,
  PapersController pPapers,
  Profile pPerson,
) async {
  final vMessenger = ScaffoldMessenger.of(pContext);
  final vTexts = AppLocalizations.of(pContext);
  final vProofs = pPapers.proofs;
  final vAsked = await askPrescriptionChoice(
    pContext,
    pPerson.name,
    pNow: pPapers.now,
    pReadPhoto: vProofs == null
        ? null
        : (pCamera) => vProofs.readPhoto(pCamera ? ProofSource.camera : ProofSource.gallery),
  );
  if (vAsked == null) {
    return;
  }
  final vAdded = await addPrescriptionReminder(
    vTexts,
    pPapers,
    pPerson,
    vAsked.label,
    vAsked.months,
    pRenewals: vAsked.renewals,
    pStart: vAsked.start,
  );
  vMessenger.showSnackBar(SnackBar(content: Text(vTexts.prescriptionAdded(vAdded, pPerson.name))));
}

/// La fiche de la personne : ce qui n'est pas un papier se range ici, une démarche, son ordonnance
/// ou un nouveau proche, au lieu d'encombrer l'écran des papiers.
Future<void> showPersonActions(
  BuildContext pContext, {
  required PapersController papers,
  required Profile adult,
  SettingsController? settings,
  ItemsController? items,
}) {
  final vTexts = AppLocalizations.of(pContext);

  return showModalBottomSheet<void>(
    context: pContext,
    builder: (pSheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const Key('person-action-procedure'),
            leading: const Icon(Icons.playlist_add_check),
            title: Text(vTexts.procTitle),
            onTap: () {
              Navigator.pop(pSheet);
              newProcedure(pContext, papers);
            },
          ),
          ListTile(
            key: const Key('person-action-prescription'),
            leading: const Icon(Icons.medication_outlined),
            title: Text(
              adult.id == Profile.meId
                  ? vTexts.prescriptionActionMe
                  : vTexts.prescriptionAction(adult.name),
            ),
            onTap: () {
              Navigator.pop(pSheet);
              askPrescriptionFor(pContext, papers, adult);
            },
          ),
          if (settings != null && items != null)
            ListTile(
              key: const Key('person-action-add'),
              leading: const Icon(Icons.person_add_alt),
              title: Text(vTexts.profileAdd),
              onTap: () {
                Navigator.pop(pSheet);
                editProfile(
                  pContext,
                  settings: settings,
                  items: items,
                  papers: papers,
                  profile: null,
                );
              },
            ),
        ],
      ),
    ),
  );
}

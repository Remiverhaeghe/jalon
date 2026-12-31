import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/fire_and_log.dart';
import '../logic/folder_groups.dart';
import '../logic/paper_tree.dart';
import '../logic/procedures.dart';
import '../logic/papers.dart';
import '../logic/profiles.dart';
import '../net/pc_link.dart';
import '../state/items_controller.dart';
import '../state/budget_alert_refresh.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../state/viewed_folder.dart';
import '../state/weekly_send_runner.dart';
import '../storage/file_sharer.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/proof_store.dart';
import '../storage/weekly_send_store.dart';
import 'child_vaccines_action.dart';
import 'prescription_dialog.dart';
import 'retention_section.dart';
import 'classeur_import_dialog.dart';
import 'folder_screen.dart';
import 'paper_import.dart';
import 'papers_dashboard.dart';
import 'paper_category_text.dart';
import 'paper_text.dart';
import 'profile_picker.dart';
import 'payslips_screen.dart';
import 'year_summary_screen.dart';
import 'people_screen.dart';
import 'borne_mark.dart';
import 'ratio_chip.dart';

/// Les dossiers de papiers : un par personne, avec ce qui manque et ce qu'il reste à faire.
class PapersScreen extends StatelessWidget {
  const PapersScreen({
    super.key,
    required this.papers,
    this.settings,
    this.items,
    this.pickFile = pickTextFile,
    this.pcBridge,
    this.pcLink = const HttpPcLink(),
    this.weeklySend,
  });

  /// Réglage du pont PC : s'il est là, l'import propose les PDF posés sur l'ordinateur.
  final PcBridgeStore? pcBridge;

  /// Échange avec le PC ; remplacé par une fausse dans les tests.
  final PcLink pcLink;

  /// Envoi hebdomadaire : s'il est prêt, la sauvegarde chiffrée part sur le PC après un import.
  final WeeklySendStore? weeklySend;

  final PapersController papers;

  /// Choix du point du Classeur ; remplacé par un faux dans les tests.
  final TextFilePicker pickFile;

  /// Réglages où se rangent les bulletins de paie saisis ; sans eux, le contrôle de paie n'est pas proposé.
  final SettingsController? settings;

  /// Abonnements dont le point du Classeur met les montants à jour ; sans eux, seuls les papiers.
  final ItemsController? items;

  /// Importe des papiers, puis dépose la sauvegarde chiffrée sur le PC quand c'est réglé.
  Future<void> _import(BuildContext pContext) async {
    final vSaved = await importPaper(
      pContext,
      papers,
      settings: settings,
      items: items,
      pcBridge: pcBridge,
      pcLink: pcLink,
    );
    final vWeekly = weeklySend;
    final vBridge = pcBridge;
    final vItems = items;
    if (vSaved && vWeekly != null && vBridge != null && vItems != null) {
      await sendBackupNow(
        pStore: vWeekly,
        pBridgeStore: vBridge,
        pLink: pcLink,
        pItems: vItems,
        pPapers: papers,
        pSettings: settings,
      );
    }
  }

  /// L'enfant dont on voit les papiers : le profil montré, quand il a une date de naissance.
  Profile? _viewedChild() {
    final vOwner = items?.view.ownerId;
    if (vOwner == null || settings == null) {
      return null;
    }
    for (final vProfile in settings!.profiles) {
      if (vProfile.id == vOwner && vProfile.isChild) {
        return vProfile;
      }
    }

    return null;
  }

  Widget _prescriptionButton(BuildContext pContext, AppLocalizations pTexts, Profile pPerson) =>
      FilledButton.tonalIcon(
        key: const Key('child-prescription'),
        onPressed: () async {
          final vMessenger = ScaffoldMessenger.of(pContext);
          final vProofs = papers.proofs;
          final vAsked = await askPrescriptionChoice(
            pContext,
            pPerson.name,
            pNow: papers.now,
            pReadPhoto: vProofs == null
                ? null
                : (pCamera) =>
                      vProofs.readPhoto(pCamera ? ProofSource.camera : ProofSource.gallery),
          );
          if (vAsked == null) {
            return;
          }
          final vAdded = await addPrescriptionReminder(
            pTexts,
            papers,
            pPerson,
            vAsked.label,
            vAsked.months,
            pRenewals: vAsked.renewals,
            pStart: vAsked.start,
          );
          vMessenger.showSnackBar(
            SnackBar(content: Text(pTexts.prescriptionAdded(vAdded, pPerson.name))),
          );
        },
        icon: const Icon(Icons.medication_outlined),
        label: Text(
          pPerson.id == Profile.meId
              ? pTexts.prescriptionActionMe
              : pTexts.prescriptionAction(pPerson.name),
        ),
      );

  /// L'adulte dont on voit les papiers (moi ou un proche sans date de naissance) ; null pour tous.
  Profile? _viewedAdult(AppLocalizations pTexts) {
    final vOwner = items?.view.ownerId;
    if (vOwner == null) {
      return null;
    }
    if (vOwner == Profile.meId) {
      return Profile(id: Profile.meId, name: pTexts.profileMe);
    }
    for (final vProfile in settings?.profiles ?? const <Profile>[]) {
      if (vProfile.id == vOwner && !vProfile.isChild) {
        return vProfile;
      }
    }

    return null;
  }

  Widget _vaccineButton(BuildContext pContext, AppLocalizations pTexts, Profile pChild) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FilledButton.tonalIcon(
          key: const Key('vaccine-schedule'),
          onPressed: () async {
            final vMessenger = ScaffoldMessenger.of(pContext);
            final vAdded = await addVaccineSchedule(pTexts, papers, pChild);
            vMessenger.showSnackBar(
              SnackBar(content: Text(pTexts.vaccineAdded(vAdded, pChild.name))),
            );
          },
          icon: const Icon(Icons.vaccines_outlined),
          label: Text(pTexts.vaccineFolderAction(pChild.name)),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          key: const Key('checkup-schedule'),
          onPressed: () async {
            final vMessenger = ScaffoldMessenger.of(pContext);
            final vAdded = await addCheckupSchedule(pTexts, papers, pChild);
            vMessenger.showSnackBar(
              SnackBar(content: Text(pTexts.checkupAdded(vAdded, pChild.name))),
            );
          },
          icon: const Icon(Icons.medical_services_outlined),
          label: Text(pTexts.checkupFolderAction(pChild.name)),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          key: const Key('child-tasks'),
          onPressed: () async {
            final vMessenger = ScaffoldMessenger.of(pContext);
            final vAdded = await addChildTasks(pTexts, papers, pChild);
            vMessenger.showSnackBar(
              SnackBar(content: Text(pTexts.childTasksAdded(vAdded, pChild.name))),
            );
          },
          icon: const Icon(Icons.assignment_outlined),
          label: Text(pTexts.childTasksAction(pChild.name)),
        ),
        const SizedBox(height: 8),
        _prescriptionButton(pContext, pTexts, pChild),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(pTexts.vaccineDisclaimer, style: Theme.of(pContext).textTheme.bodySmall),
        ),
      ],
    ),
  );

  /// Change un dossier de profil : « Moi » ou l'un des proches.
  Future<void> _moveFolder(BuildContext pContext, PaperFolder pFolder) async {
    final vTexts = AppLocalizations.of(pContext);
    final vOwner = await showModalBottomSheet<String>(
      context: pContext,
      builder: (pSheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(vTexts.profileMoveTitle(pFolder.name))),
            for (final vOption in [
              Profile(id: Profile.meId, name: vTexts.profileMe),
              ...settings!.profiles,
            ])
              ListTile(
                key: Key('move-to-${vOption.id.isEmpty ? 'me' : vOption.id}'),
                leading: Icon(
                  vOption.id == pFolder.ownerId
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text(vOption.name),
                onTap: () => Navigator.pop(pSheet, vOption.id),
              ),
          ],
        ),
      ),
    );
    if (vOwner != null && vOwner != pFolder.ownerId) {
      await papers.setFolderOwner(pFolder.id, vOwner);
    }
  }

  Future<void> _newFolder(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    final vController = TextEditingController();
    final vName = await showDialog<String>(
      context: pContext,
      builder: (pDialog) => AlertDialog(
        title: Text(vTexts.papersNewFolder),
        content: TextField(
          key: const Key('folder-name'),
          controller: vController,
          autofocus: true,
          decoration: InputDecoration(labelText: vTexts.papersFolderName),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(pDialog), child: Text(vTexts.papersCancel)),
          FilledButton(
            key: const Key('folder-save'),
            onPressed: () => Navigator.pop(pDialog, vController.text.trim()),
            child: Text(vTexts.papersSave),
          ),
        ],
      ),
    );
    if (vName != null && vName.isNotEmpty) {
      await papers.addFolder(vName, pOwnerId: items?.view.ownerId ?? '');
    }
  }

  Future<void> _newProcedure(BuildContext pContext) async {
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
    final vFolder = await papers.addFolder(procedureName(vTexts, vId));
    for (final vStep in procedureSteps[vId]!) {
      await papers.addTodo(vFolder.id, vStep.kind, procedureStepLabel(vTexts, vStep.key));
    }
  }

  /// Le choix de la personne, en haut de l'écran, quand les réglages et les éléments sont là.
  Widget? _picker() {
    final vSettings = settings;
    final vItems = items;

    return vSettings == null || vItems == null
        ? null
        : ProfilePicker(settings: vSettings, items: vItems, papers: papers);
  }

  /// Deux compteurs en fraction : papiers là sur papiers attendus, démarches faites sur démarches
  /// au total ; la phrase pour la lecture d'écran dit aussi ce qui manque.
  Widget _folderCounts(AppLocalizations pTexts, String pFolderId) {
    final vCoverage = papers.coverageFor(pFolderId);
    final vProgress = papers.todoProgressFor(pFolderId);

    return Semantics(
      label: pTexts.papersFolderRatio(
        vCoverage.have,
        vCoverage.expected,
        vProgress.done,
        vProgress.total,
      ),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RatioChip(
            key: Key('folder-missing-$pFolderId'),
            icon: Icons.description_outlined,
            value: vCoverage.have,
            total: vCoverage.expected,
            color: Colors.amber,
          ),
          const SizedBox(width: 6),
          RatioChip(
            key: Key('folder-todos-$pFolderId'),
            icon: Icons.task_alt,
            value: vProgress.done,
            total: vProgress.total,
            color: Colors.lightBlue,
          ),
        ],
      ),
    );
  }

  /// Les types de papiers du dossier : une pastille icône et nombre par catégorie, rien si vide.
  Widget? _typePills(AppLocalizations pTexts, String pFolderId) {
    final vTree = buildPaperTree(papers.papersFor(pFolderId));
    if (vTree.isEmpty) {
      return null;
    }

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          for (final vBranch in vTree)
            Tooltip(
              message: paperCategoryName(pTexts, vBranch.category),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(paperCategoryIcon(vBranch.category), size: 16),
                  const SizedBox(width: 4),
                  Text('${vBranch.count}'),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// L'en-tête d'une personne : icône et prénom.
  Widget _groupHeader(BuildContext pContext, AppLocalizations pTexts, String pOwnerId) {
    final vName = pOwnerId == Profile.meId
        ? pTexts.profileMe
        : (settings?.profiles.where((pOne) => pOne.id == pOwnerId).firstOrNull?.name ?? '');

    return Padding(
      key: Key('group-${pOwnerId.isEmpty ? 'me' : pOwnerId}'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          const Icon(Icons.person_outline, size: 20),
          const SizedBox(width: 8),
          Text(vName, style: Theme.of(pContext).textTheme.titleSmall),
        ],
      ),
    );
  }

  /// Les actions de l'écran en une rangée d'icônes sous le titre.
  Widget _actionBar(BuildContext pContext, AppLocalizations pTexts) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton.filledTonal(
          key: const Key('import-classeur'),
          icon: const Icon(Icons.drive_folder_upload_outlined),
          tooltip: pTexts.classeurImport,
          onPressed: () => importClasseur(pContext, papers, pickFile, pItems: items),
        ),
        IconButton.filledTonal(
          key: const Key('open-year-summary'),
          icon: const Icon(Icons.summarize_outlined),
          tooltip: pTexts.yearSummaryOpen,
          onPressed: () => Navigator.of(pContext).push(
            MaterialPageRoute<void>(
              builder: (_) => YearSummaryScreen(
                papers: papers,
                settings: settings,
                folderIds: {
                  for (final vF in papers.foldersOfView(items?.view ?? const ProfileView.all()))
                    vF.id,
                },
                now: papers.now,
              ),
            ),
          ),
        ),
        IconButton.filledTonal(
          key: const Key('new-procedure'),
          icon: const Icon(Icons.playlist_add_check),
          tooltip: pTexts.procTitle,
          onPressed: () => _newProcedure(pContext),
        ),
        if (settings case final SettingsController vSettings)
          IconButton.filledTonal(
            key: const Key('open-people'),
            icon: const Icon(Icons.groups_outlined),
            tooltip: pTexts.peopleOpen,
            onPressed: () => Navigator.of(pContext).push(
              MaterialPageRoute<void>(
                builder: (_) => PeopleScreen(settings: vSettings, papers: papers),
              ),
            ),
          ),
        if (settings case final SettingsController vSettings)
          IconButton.filledTonal(
            key: const Key('open-payslips'),
            icon: const Icon(Icons.fact_check_outlined),
            tooltip: pTexts.payslipsTitle,
            onPressed: () => Navigator.of(pContext).push(
              MaterialPageRoute<void>(
                builder: (_) => PayslipsScreen(
                  settings: vSettings,
                  papers: papers,
                  statementLines: storedStatementLines(pPapers: papers),
                  pcBridge: pcBridge,
                  pcLink: pcLink,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.papersTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new-folder'),
        onPressed: () => _newFolder(pContext),
        icon: const Icon(Icons.create_new_folder_outlined),
        label: Text(vTexts.papersNewFolder),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([papers, ?items]),
        builder: (pBuilder, _) {
          final vFolders = papers.foldersOfView(items?.view ?? const ProfileView.all());
          if (items != null && vFolders.isEmpty) {
            // Un proche sans dossier : il se crée seul, sans attendre un geste
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => fireAndLog(
                'dossier du proche affiché',
                ensureViewedFolder(papers, items!.view, settings?.profiles ?? const []),
              ),
            );
          }
          final vChild = _viewedChild();
          final vPicker = _picker();
          final vGroups = groupFoldersByOwner(vFolders, settings?.profiles ?? const []);
          if (vFolders.isEmpty && vChild == null) {
            return Column(
              children: [
                ?vPicker,
                _actionBar(pContext, vTexts),
                Expanded(
                  child: Center(
                    child: EmptyNote(
                      text: vTexts.papersEmpty,
                      icon: Icons.folder_copy_outlined,
                      family: DueFamily.warranty,
                    ),
                  ),
                ),
              ],
            );
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              ?vPicker,
              _actionBar(pContext, vTexts),
              if (vChild != null) _vaccineButton(pContext, vTexts, vChild),
              if (vChild == null)
                if (_viewedAdult(vTexts) case final Profile vAdult)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _prescriptionButton(pContext, vTexts, vAdult),
                    ),
                  ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: FilledButton.icon(
                  key: const Key('import-paper'),
                  onPressed: () => _import(pContext),
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Text(vTexts.importTitle),
                ),
              ),
              PapersDashboard(
                papers: papers,
                settings: settings,
                folderIds: {for (final vF in vFolders) vF.id},
              ),
              RetentionSection(papers: papers, folderIds: {for (final vF in vFolders) vF.id}),
              for (final vGroup in vGroups) ...[
                if (vGroups.length > 1) _groupHeader(pContext, vTexts, vGroup.ownerId),
                for (final vFolder in vGroup.folders)
                  ListTile(
                    key: Key('folder-${vFolder.id}'),
                    onLongPress: settings == null ? null : () => _moveFolder(pContext, vFolder),
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(vFolder.name),
                    subtitle: _typePills(vTexts, vFolder.id),
                    trailing: _folderCounts(vTexts, vFolder.id),
                    onTap: () => Navigator.of(pContext).push(
                      MaterialPageRoute<void>(
                        builder: (_) => FolderScreen(
                          papers: papers,
                          folderId: vFolder.id,
                          items: items,
                          settings: settings,
                          pcBridge: pcBridge,
                          weeklySend: weeklySend,
                          pcLink: pcLink,
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

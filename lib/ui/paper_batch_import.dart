import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/import_duplicates.dart';
import '../logic/import_report.dart';
import '../logic/fire_and_log.dart';
import '../logic/money.dart';
import '../logic/activity_log.dart';
import '../logic/contact_role.dart';
import '../logic/paper_contact.dart';
import '../logic/paper_reader.dart';
import '../logic/owner_match.dart';
import '../logic/papers.dart';
import '../logic/profiles.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../state/items_controller.dart';
import '../state/my_name_store.dart';
import '../state/owner_filing.dart';
import '../state/paper_fill.dart';
import 'import_progress.dart';
import 'paper_import.dart';
import 'paper_text.dart';

/// Un papier d'un lot : le fichier rangé, ce qui en a été lu et le papier qui en sortira.
class _Row {
  _Row({required this.id, required this.proof, required this.reading, required this.textFound});

  final String id;
  final String proof;
  final PaperReading reading;
  final bool textFound;

  /// Choix (ou correction) de l'utilisateur ; null tant que rien n'est confirmé.
  Paper? paper;
  bool selected = true;

  /// Vrai quand l'utilisateur a dit que la personne lue n'est pas un titulaire.
  bool contact = false;
}

/// Le papier d'une ligne rangé dans le dossier [pFolder] : la sorte et le mois lus, sinon « autre »
/// et le mois en cours.
Paper _paperFor(_Row pRow, String pFolder, DateTime pNow) {
  final vKind = pRow.reading.kind ?? PaperKind.other;
  final vPeriod = pRow.reading.period ?? DateTime(pNow.year, pNow.month);

  return Paper(
    id: pRow.id,
    folderId: pFolder,
    kind: vKind,
    period: periodOf(vPeriod, vKind.cadence),
    proof: pRow.proof,
  );
}

/// Sans aucun dossier, un premier dossier « Mon dossier » se crée seul, au nom du propriétaire de
/// l'appli, pour que le premier papier trouve sa place sans geste de plus.
Future<void> ensureFirstFolder(
  PapersController pPapers,
  AppLocalizations pTexts,
  ItemsController? pItems,
) async {
  if (pPapers.folders.isEmpty) {
    await pPapers.addFolder(pTexts.paperDefaultFolder, pOwnerId: pItems?.view.ownerId ?? '');
  }
}

/// Une personne lue sur un papier sans dossier reçoit son dossier et sa fiche tout de suite, sans
/// bouton : le papier est rangé chez elle. Sans aucun dossier et sans nom lu, « Mon dossier » sert.
Future<List<Profile>> _autoFolders(
  List<_Row> pRows,
  PapersController pPapers,
  AppLocalizations pTexts,
  SettingsController? pSettings,
  ItemsController? pItems,
) async {
  final vMade = <String, PaperFolder?>{};
  final vCreated = <Profile>[];
  for (final vRow in pRows.where((pRow) => pRow.paper == null)) {
    final vName = vRow.reading.person;
    PaperFolder? vFolder;
    if (vName != null && vMade.containsKey(vName)) {
      vFolder = vMade[vName];
    } else if (vName != null) {
      final vFiling = await ownerForName(
        pSettings,
        pPapers,
        vName,
        pContact: vRow.reading.personKind,
      );
      if (vFiling.created != null) {
        vCreated.add(vFiling.created!);
      }
      if (vFiling.contact == null) {
        vFolder = await pPapers.addFolder(vName, pOwnerId: vFiling.ownerId);
        if (pSettings != null) {
          await fillContact(
            pSettings,
            pPapers.newId,
            vName,
            vRow.reading.contact ?? const PaperContact(),
          );
        }
      } else if (pSettings != null) {
        // Un contact (conseillère, locataire…) : une fiche qui ne trie rien, avec seulement le
        // téléphone et l'e-mail lus à côté de son nom (l'adresse sous la salutation est celle du
        // destinataire, pas la sienne).
        await fillContact(
          pSettings,
          pPapers.newId,
          vName,
          vRow.reading.personContact ?? const PaperContact(),
          pRole: personRoleOf(vFiling.contact!),
        );
      }
      vMade[vName] = vFolder;
    }
    if (vFolder == null) {
      // Sans nom lu, ou pour un contact : le papier va chez la personne affichée à l'écran
      // (« moi » en vue « tous »)
      if (pPapers.folders.isEmpty) {
        await ensureFirstFolder(pPapers, pTexts, pItems);
      }
      final vShown = pItems?.view.ownerId ?? Profile.meId;
      final vOwn = [
        for (final vOne in pPapers.folders)
          if (vOne.ownerId == vShown) vOne,
      ];
      if (vOwn.length == 1) {
        vFolder = vOwn.first;
      } else if (vOwn.isEmpty && pPapers.folders.length == 1) {
        vFolder = pPapers.folders.first;
      }
    }
    if (vFolder != null) {
      vRow.paper = _paperFor(vRow, vFolder.id, pPapers.now);
      vRow.selected = true;
    }
  }

  return vCreated;
}

/// Un proche créé d'office par l'import est retiré, et ses dossiers repassent à « moi » : rien
/// n'est effacé.
Future<void> _forgetRelatives(
  SettingsController? pSettings,
  PapersController pPapers,
  List<Profile> pRelatives,
) async {
  if (pSettings == null) {
    return;
  }
  for (final vRelative in pRelatives) {
    await pSettings.removeProfile(vRelative.id);
    for (final vFolder in pPapers.folders.where((pOne) => pOne.ownerId == vRelative.id).toList()) {
      await pPapers.setFolderOwner(vFolder.id, Profile.meId);
    }
  }
}

/// Un papier à deux noms (compte joint, avis d'impôt du couple) se range aussi chez la seconde
/// personne, avec le même fichier. Rend les proches créés pour l'occasion.
Future<List<Profile>> _fileTwins(
  List<Paper> pChosen,
  List<_Row> pRows,
  PapersController pPapers,
  SettingsController? pSettings,
) async {
  final vCreated = <Profile>[];
  if (pSettings == null || pSettings.myName == null) {
    return vCreated;
  }
  final vTwins = <Paper>[];
  for (final vPaper in pChosen) {
    final vRow = pRows.firstWhere((pRow) => pRow.proof == vPaper.proof);
    if (vRow.reading.people.length < 2) {
      continue;
    }
    final vHere = pPapers.folders.firstWhere((pFolder) => pFolder.id == vPaper.folderId);
    for (final vName in vRow.reading.people) {
      final vMatch = matchOwner(vName, pSettings.myName, pSettings.profiles);
      if (vMatch.kind != OwnerKind.unknown && vMatch.ownerId == vHere.ownerId) {
        continue;
      }
      if (vMatch.kind == OwnerKind.unknown && sameName(vName, vHere.name)) {
        continue;
      }
      final vContactKind = vRow.reading.peopleKinds[vName];
      if (vMatch.kind == OwnerKind.unknown && vContactKind != null) {
        // Un contact n'a ni dossier ni proche : seule sa fiche se crée
        await fillContact(
          pSettings,
          pPapers.newId,
          vName,
          const PaperContact(),
          pRole: personRoleOf(vContactKind),
        );
        continue;
      }
      var vOwner = vMatch.ownerId;
      if (vMatch.kind == OwnerKind.unknown) {
        final vFiling = await ownerForName(pSettings, pPapers, vName);
        vOwner = vFiling.ownerId;
        if (vFiling.created != null) {
          vCreated.add(vFiling.created!);
        }
      }
      final vOwn = [
        for (final vFolder in pPapers.folders)
          if (vFolder.ownerId == vOwner) vFolder,
      ];
      final vTarget =
          vOwn.where((pFolder) => sameName(pFolder.name, vName)).firstOrNull ??
          vOwn.firstOrNull ??
          await pPapers.addFolder(vName, pOwnerId: vOwner);
      vTwins.add(
        Paper(
          id: pPapers.newId(),
          folderId: vTarget.id,
          kind: vPaper.kind,
          period: vPaper.period,
          proof: vPaper.proof,
          bank: vPaper.bank,
          account: vPaper.account,
        ),
      );
    }
  }
  await pPapers.addPapers(vTwins);

  return vCreated;
}

/// Importe plusieurs PDF d'un coup : chacun est rangé chiffré et lu sur le téléphone, puis une
/// seule liste montre la sorte, le mois et le dossier compris pour chacun. Un toucher corrige une
/// ligne, un bouton range tout. Rend vrai quand au moins un papier est rangé.
Future<bool> importPaperBatch(
  BuildContext pContext,
  PapersController pPapers, {
  SettingsController? settings,
  ItemsController? items,
  List<Uint8List>? pickedBytes,

  /// Appelé avec le rang des fichiers récupérés dont un papier est rangé ; rend une ligne de plus
  /// pour le message final, ou null.
  Future<String?> Function(Set<int> pFiled)? onFiled,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  final vMessenger = ScaffoldMessenger.of(pContext);
  final vProofs = pPapers.proofs;
  if (vProofs == null) {
    vMessenger.showSnackBar(SnackBar(content: Text(vTexts.importNoFolder)));

    return false;
  }
  final vSpan = startSpan('import', 'import par lot');
  // Chaque fichier récupéré est rangé seul : on sait ainsi de quel fichier vient chaque papier
  final vOrigin = <String, int>{};
  final vKept = <(String, String)>[];
  final vRows = <_Row>[];
  await withImportProgress(pContext, (pProgress) async {
    if (pickedBytes == null) {
      vKept.addAll(await vProofs.addPdfs(pPapers.newId));
    } else {
      for (var vAt = 0; vAt < pickedBytes.length; vAt++) {
        pProgress.report(vAt + 1, pickedBytes.length);
        final vOne = await vProofs.addFileBytes(pPapers.newId, [pickedBytes[vAt]]);
        for (final (_, vProof) in vOne) {
          vOrigin[vProof] = vAt;
        }
        vKept.addAll(vOne);
      }
    }
    for (final (vId, vName) in vKept) {
      pProgress.report(vRows.length + 1, vKept.length);
      final vText = await vProofs.searchText(vName);
      final vReading = readPaper(vText ?? '', pPapers.folders);
      final vRow = _Row(id: vId, proof: vName, reading: vReading, textFound: vText != null);
      // Un seul dossier : inutile de le demander
      final vFolder =
          vReading.folderId ?? (pPapers.folders.length == 1 ? pPapers.folders.first.id : null);
      if (vFolder != null) {
        vRow.paper = _paperFor(vRow, vFolder, pPapers.now);
      }
      vRows.add(vRow);
    }
  });
  if (vKept.isEmpty) {
    vSpan.end('aucun fichier');

    return false;
  }
  final vNewRelatives = await _autoFolders(vRows, pPapers, vTexts, settings, items);
  final vDuplicates = duplicateIndexes([for (final vRow in vRows) vRow.paper], pPapers.data.papers);
  for (final vAt in vDuplicates) {
    vRows[vAt].selected = false;
  }
  vSpan.note(
    '${vRows.length} fichiers, ${vRows.where((pRow) => pRow.paper != null).length} classés d\'office',
  );
  if (!pContext.mounted) {
    await _removeAll(pPapers, vRows);

    return false;
  }
  final vChosen = await showDialog<List<Paper>>(
    context: pContext,
    builder: (_) => _BatchDialog(rows: vRows, papers: pPapers, settings: settings),
  );
  if (vChosen == null) {
    vSpan.end('annulé par l\'utilisateur');
    await _removeAll(pPapers, vRows);
    await _forgetRelatives(settings, pPapers, vNewRelatives);

    return false;
  }
  final vKeep = {for (final vPaper in vChosen) vPaper.proof};
  await _removeAll(pPapers, [
    for (final vRow in vRows)
      if (!vKeep.contains(vRow.proof)) vRow,
  ]);
  await pPapers.addPapers(vChosen);
  vNewRelatives.addAll(await _fileTwins(vChosen, vRows, pPapers, settings));
  String? vExtraLine;
  if (onFiled != null) {
    vExtraLine = await onFiled({
      for (final vPaper in vChosen)
        if (vOrigin[vPaper.proof] != null) vOrigin[vPaper.proof]!,
    });
  }
  final vFilled = <PaperFill>{};
  final vUndo = <Future<void> Function()>[];
  if (vNewRelatives.isNotEmpty) {
    vUndo.add(() => _forgetRelatives(settings, pPapers, vNewRelatives));
  }
  if (settings != null) {
    for (final vPaper in vChosen) {
      final vRow = vRows.firstWhere((pRow) => pRow.proof == vPaper.proof);
      vFilled.addAll(
        await fillFromPaper(
          pSettings: settings,
          pPapers: pPapers,
          pItems: items,
          pUndo: vUndo,
          pHoldingName: vTexts.paperKindLifeInsurance,
          pAccountName: (pAccount) => vTexts
              .accountHoldingName(
                pAccount.bank.label,
                pAccount.type ?? vTexts.accountDefaultType,
                pAccount.reference,
              )
              .trim()
              .replaceAll(RegExp(r'\s+'), ' '),
          pHomeInsuranceName: vTexts.homeInsuranceName,
          pLoanInsuranceEndName: vTexts.loanInsuranceEndName,
          pBillTitle: (pBill) => billTitle(vTexts, pBill),
          pSettlementTitle: (pSettlement) => settlementTitle(vTexts, pSettlement),
          pCoefficientTitle: (pNow, pBefore) => vTexts.coefficientChangedTitle(pNow, pBefore),
          pPriceRiseTitle: (pVendor, pBefore, pAfter, pPercent) => vTexts.priceRiseTitle(
            pVendor,
            formatMoney(pBefore, pLanguage: vLanguage),
            formatMoney(pAfter, pLanguage: vLanguage),
            pPercent,
          ),
          pBalanceTitle: () => vTexts.balanceIncoherentTitle,
          pLeaveReminderName: (pEnd) =>
              vTexts.leaveReminderName(DateFormat.yMMMd(vLanguage).format(pEnd)),
          pSearchReminderName: () => vTexts.searchReminderName,
          pChequeReminderName: (pCents) =>
              vTexts.chequeReminderName(formatMoney(pCents, pLanguage: vLanguage)),
          pBillIncoherentTitle: () => vTexts.billIncoherentTitle,
          pChequeMissingTitle: (pCents) =>
              vTexts.chequeMissingTitle(formatMoney(pCents, pLanguage: vLanguage)),
          pEnergyChequeTitle: (pCents) =>
              vTexts.energyChequeTitle(formatMoney(pCents, pLanguage: vLanguage)),
          pPaper: vPaper,
          pReading: vRow.reading,
          pFolders: pPapers.folders,
        ),
      );
    }
  }
  final vReport = importReport([
    for (final vPaper in vChosen)
      (
        textFound: vRows.firstWhere((pRow) => pRow.proof == vPaper.proof).textFound,
        kindKnown: vRows.firstWhere((pRow) => pRow.proof == vPaper.proof).reading.kind != null,
      ),
  ]);
  vSpan.end(
    '${vChosen.length} papiers rangés sur ${vRows.length}, ${vReport.unreadable} sans texte lu, '
    '${vReport.unknown} de sorte inconnue'
    '${vFilled.isEmpty ? '' : ', repris : ${vFilled.map((pFill) => pFill.name).join(', ')}'}',
  );
  vMessenger.showSnackBar(
    SnackBar(
      content: Text(
        [
          vTexts.importManyDone(vChosen.length),
          if (vReport.unreadable > 0) vTexts.importReportUnreadable(vReport.unreadable),
          if (vReport.unknown > 0) vTexts.importReportUnknown(vReport.unknown),
          ?vExtraLine,
          for (final vRelative in vNewRelatives) vTexts.importNewRelative(vRelative.name),
          if (vFilled.contains(PaperFill.tax)) vTexts.importTaxDone,
          if (vFilled.contains(PaperFill.payslip)) vTexts.importPayslipDone,
          if (vFilled.contains(PaperFill.identity)) vTexts.importIdentityDone,
          if (vFilled.contains(PaperFill.invoice)) vTexts.importInvoiceDone,
          if (vFilled.contains(PaperFill.holding)) vTexts.importHoldingDone,
          if (vFilled.contains(PaperFill.holdingCosts)) vTexts.importHoldingCostsDone,
          if (vFilled.contains(PaperFill.bill)) vTexts.importBillDone,
          if (vFilled.contains(PaperFill.loan)) vTexts.importLoanDone,
          if (vFilled.contains(PaperFill.loanContract)) vTexts.importLoanContractDone,
          if (vFilled.contains(PaperFill.homeInsurance)) vTexts.importHomeInsuranceDone,
          if (vFilled.contains(PaperFill.settlement)) vTexts.importSettlementDone,
          if (vFilled.contains(PaperFill.productSheet)) vTexts.importProductSheetDone,
          if (vFilled.contains(PaperFill.contract)) vTexts.importContractDone,
          if (vFilled.contains(PaperFill.workContract)) vTexts.importWorkContractDone,
          if (vFilled.contains(PaperFill.rentPayment)) vTexts.importRentPaymentDone,
          if (vFilled.contains(PaperFill.pension)) vTexts.importPensionDone,
          if (vFilled.contains(PaperFill.energyCheque)) vTexts.importEnergyChequeDone,
          if (vFilled.contains(PaperFill.billChecked)) vTexts.importBillCheckedDone,
          if (vFilled.contains(PaperFill.balanceChecked)) vTexts.importBalanceCheckedDone,
          if (vFilled.contains(PaperFill.statementDebits)) vTexts.importStatementDebitsDone,
          if (vFilled.contains(PaperFill.invoiceItem)) vTexts.importInvoiceItemDone,
          if (vFilled.contains(PaperFill.statementEmployer)) vTexts.importStatementEmployerDone,
          if (vFilled.contains(PaperFill.accountHolding)) vTexts.importAccountDone,
        ].join('\n'),
      ),
      action: vUndo.isEmpty
          ? null
          : SnackBarAction(
              key: const Key('import-undo-fill'),
              label: vTexts.importUndoFill,
              onPressed: () => fireAndLog('annulation du remplissage', runUndo(vUndo)),
            ),
    ),
  );

  return vChosen.isNotEmpty;
}

Future<void> _removeAll(PapersController pPapers, List<_Row> pRows) async {
  for (final vRow in pRows) {
    await pPapers.proofs?.remove(vRow.proof);
  }
}

class _BatchDialog extends StatefulWidget {
  const _BatchDialog({required this.rows, required this.papers, this.settings});

  final List<_Row> rows;
  final PapersController papers;
  final SettingsController? settings;

  @override
  State<_BatchDialog> createState() => _BatchDialogState();
}

class _BatchDialogState extends State<_BatchDialog> {
  bool _already(Paper pPaper) => widget.papers
      .papersFor(pPaper.folderId)
      .any((pOther) => pOther.kind == pPaper.kind && pOther.period == pPaper.period);

  /// Personnes lues sur des lignes sans dossier, sans doublon.
  List<String> get _missingPeople => {
    for (final vRow in widget.rows)
      if (vRow.paper == null && vRow.reading.person != null) vRow.reading.person!,
  }.toList();

  /// Crée le dossier de chaque personne lue sans dossier et y range ses lignes.
  Future<void> _createFolders() async {
    final vFolders = <String, PaperFolder>{};
    for (final vName in _missingPeople) {
      vFolders[vName] = await widget.papers.addFolder(vName);
      final vSettings = widget.settings;
      if (vSettings != null) {
        final vFrom = widget.rows.firstWhere((pRow) => pRow.reading.person == vName);
        await fillContact(
          vSettings,
          widget.papers.newId,
          vName,
          vFrom.reading.contact ?? const PaperContact(),
        );
      }
    }
    setState(() {
      for (final vRow in widget.rows) {
        final vFolder = vFolders[vRow.reading.person];
        if (vRow.paper == null && vFolder != null) {
          vRow.paper = _paperFor(vRow, vFolder.id, widget.papers.now);
          vRow.selected = true;
        }
      }
    });
  }

  /// La personne lue sur la ligne n'est pas un titulaire : sa fiche contact se crée, le dossier et
  /// le proche créés d'office pour elle s'en vont (rien n'y est encore rangé) et le papier va chez
  /// « moi ».
  Future<void> _makeContact(_Row pRow) async {
    final vName = pRow.reading.person;
    final vSettings = widget.settings;
    if (vName == null || vSettings == null) {
      return;
    }
    final vPapers = widget.papers;
    final vOld = pRow.paper == null
        ? null
        : vPapers.folders.where((pFolder) => pFolder.id == pRow.paper!.folderId).firstOrNull;
    await fillContact(
      vSettings,
      vPapers.newId,
      vName,
      pRow.reading.personContact ?? const PaperContact(),
      pRole: personRoleOf(pRow.reading.personKind ?? ContactKind.professional),
    );
    final vMine = vPapers.folders
        .where((pFolder) => pFolder.ownerId == Profile.meId && pFolder.id != vOld?.id)
        .firstOrNull;
    if (vOld != null && vMine != null && sameName(vOld.name, vName)) {
      final vOthers = widget.rows.where(
        (pOther) => pOther != pRow && pOther.paper?.folderId == vOld.id,
      );
      if (vOthers.isEmpty && vPapers.papersFor(vOld.id).isEmpty) {
        if (vOld.ownerId != Profile.meId) {
          await vSettings.removeProfile(vOld.ownerId);
        }
        await vPapers.removeFolder(vOld.id);
      }
    }
    final vTarget =
        vMine ??
        (vOld != null && vOld.ownerId == Profile.meId ? vOld : null) ??
        vPapers.folders.where((pFolder) => pFolder.ownerId == Profile.meId).firstOrNull;
    setState(() {
      pRow.contact = true;
      pRow.paper = vTarget == null ? null : _paperFor(pRow, vTarget.id, vPapers.now);
      pRow.selected = vTarget != null;
    });
  }

  Future<void> _edit(_Row pRow) async {
    final vPaper = await askPaperImport(
      context,
      id: pRow.id,
      proof: pRow.proof,
      reading: pRow.reading,
      textFound: pRow.textFound,
      folders: widget.papers.folders,
      now: widget.papers.now,
      onCreateFolder: (pName) => folderForName(widget.settings, widget.papers, pName),
      onFillContact: widget.settings == null
          ? null
          : (pName, pContact) =>
                fillContact(widget.settings!, widget.papers.newId, pName, pContact),
    );
    if (vPaper != null) {
      setState(() {
        pRow.paper = vPaper;
        pRow.selected = true;
      });
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();
    final vReady = [
      for (final vRow in widget.rows)
        if (vRow.selected && vRow.paper != null) vRow.paper!,
    ];

    return AlertDialog(
      title: Text(vTexts.importManyTitle(widget.rows.length)),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final (vAt, vRow) in widget.rows.indexed)
              CheckboxListTile(
                key: Key('batch-row-$vAt'),
                value: vRow.selected && vRow.paper != null,
                onChanged: vRow.paper == null
                    ? null
                    : (pValue) => setState(() => vRow.selected = pValue ?? false),
                title: Text(
                  vRow.paper == null
                      ? vTexts.importManyFolderMissing
                      : paperKindLabel(vTexts, vRow.paper!.kind),
                ),
                subtitle: vRow.paper == null
                    ? null
                    : Text(
                        '${vRow.paper!.kind.cadence == PaperCadence.monthly ? DateFormat.yMMMM(vLocale).format(vRow.paper!.period) : vRow.paper!.period.year}'
                        ' · ${widget.papers.folders.firstWhere((pFolder) => pFolder.id == vRow.paper!.folderId).name}'
                        '${_already(vRow.paper!) ? ' · ${vTexts.importManyDuplicate}' : ''}',
                      ),
                secondary: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (vRow.reading.person != null && !vRow.contact && widget.settings != null)
                      IconButton(
                        key: Key('batch-contact-$vAt'),
                        icon: const Icon(Icons.support_agent_outlined),
                        tooltip: vTexts.importManyNotHolder,
                        onPressed: () => _makeContact(vRow),
                      ),
                    IconButton(
                      key: Key('batch-edit-$vAt'),
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: vTexts.importManyEdit,
                      onPressed: () => _edit(vRow),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        if (_missingPeople.isNotEmpty)
          TextButton(
            key: const Key('batch-create-folders'),
            onPressed: _createFolders,
            child: Text(vTexts.importManyCreateFolders(_missingPeople.length)),
          ),
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('batch-save'),
          onPressed: vReady.isEmpty ? null : () => Navigator.pop(pContext, vReady),
          child: Text(vTexts.importManySave(vReady.length)),
        ),
      ],
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/activity_log.dart';
import '../logic/fire_and_log.dart';
import '../logic/income_tax_settlement.dart';
import '../logic/paper_contact.dart';
import '../logic/people.dart';
import '../logic/paper_reader.dart';
import '../logic/property_tax_reader.dart';
import '../logic/money.dart';
import '../logic/papers.dart';
import '../logic/tax_notice.dart';
import '../net/pc_link.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../state/items_controller.dart';
import '../state/owner_filing.dart';
import '../state/paper_fill.dart';
import '../storage/file_sharer.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/proof_store.dart';
import 'paper_batch_import.dart';
import 'paper_text.dart';
import 'pc_box_picker.dart';

/// Valeur de la feuille de choix pour « plusieurs PDF ».
const _manyPdfs = 'pdfs';

/// Valeur de la feuille de choix pour « les PDF posés sur le PC ».
const _fromPc = 'pc';

/// Importe un document (PDF, photo ou scan) : il est rangé chiffré, son texte est lu sur le
/// téléphone, la sorte, le mois et la personne en sont déduits, puis l'utilisateur confirme ou
/// corrige avant que le papier soit rangé dans le dossier. Rend vrai quand un papier est rangé.
Future<bool> importPaper(
  BuildContext pContext,
  PapersController pPapers, {
  SettingsController? settings,
  ItemsController? items,
  PcBridgeStore? pcBridge,
  PcLink pcLink = const HttpPcLink(),
  bool fromPcDirectly = false,
  BytesFilesPicker pickPhotos = pickGalleryBytes,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  final vMessenger = ScaffoldMessenger.of(pContext);
  final vProofs = pPapers.proofs;
  if (vProofs == null) {
    vMessenger.showSnackBar(SnackBar(content: Text(vTexts.importNoFolder)));

    return false;
  }
  await ensureFirstFolder(pPapers, vTexts, items);
  if (!pContext.mounted) {
    return false;
  }
  final vSource = fromPcDirectly && pcBridge != null
      ? _fromPc
      : await showModalBottomSheet<Object>(
          context: pContext,
          builder: (pSheet) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (vPick, vIcon, vLabel) in [
                  (ProofSource.pdf, Icons.picture_as_pdf_outlined, vTexts.proofPdf),
                  (_manyPdfs, Icons.library_books_outlined, vTexts.importMany),
                  if (pcBridge != null) (_fromPc, Icons.computer_outlined, vTexts.statementsFromPc),
                  (ProofSource.camera, Icons.photo_camera_outlined, vTexts.proofCamera),
                  (ProofSource.gallery, Icons.photo_library_outlined, vTexts.proofGallery),
                  if (defaultTargetPlatform == TargetPlatform.android)
                    (ProofSource.scan, Icons.document_scanner_outlined, vTexts.proofScan),
                ])
                  ListTile(
                    key: Key('import-${vPick is ProofSource ? vPick.name : vPick}'),
                    leading: Icon(vIcon),
                    title: Text(vLabel),
                    onTap: () => Navigator.pop(pSheet, vPick),
                  ),
              ],
            ),
          ),
        );
  if (vSource == null) {
    return false;
  }
  if (vSource == ProofSource.gallery) {
    final vPhotos = await pickPhotos();
    noteActivity('import', 'photos cochées dans la galerie : ${vPhotos.length}');
    if (vPhotos.isEmpty || !pContext.mounted) {
      return false;
    }

    return importPaperBatch(
      pContext,
      pPapers,
      settings: settings,
      items: items,
      pickedBytes: vPhotos,
    );
  }
  if (vSource == _manyPdfs) {
    noteActivity('import', 'choix multiple : ${vSource is ProofSource ? vSource.name : vSource}');
    if (!pContext.mounted) {
      return false;
    }

    return importPaperBatch(pContext, pPapers, settings: settings, items: items);
  }
  if (vSource == _fromPc && pcBridge != null) {
    if (!pContext.mounted) {
      return false;
    }
    final vResult = await pickFromPc(pContext, pcBridge, pcLink);
    if (!pContext.mounted) {
      return false;
    }
    if (vResult.message != null) {
      vMessenger.showSnackBar(SnackBar(content: Text(vResult.message!)));

      return false;
    }
    if (vResult.files.isEmpty) {
      return false;
    }

    return importPaperBatch(
      pContext,
      pPapers,
      settings: settings,
      items: items,
      pickedBytes: vResult.files,
      onFiled: (pFiled) async {
        final vMoved = await archiveOnPc(pcBridge, pcLink, vResult, pFiled);

        return vMoved > 0 ? vTexts.pcBoxArchived(vMoved) : null;
      },
    );
  }
  if (vSource is! ProofSource) {
    return false;
  }
  final vSpan = startSpan('import', 'import ${vSource.name}');
  final vId = pPapers.newId();
  final vName = await vProofs.add(vId, vSource);
  if (vName == null) {
    vSpan.end('fichier non obtenu', pLevel: LogLevel.warning);
    vMessenger.showSnackBar(SnackBar(content: Text(vTexts.importNotRead)));

    return false;
  }
  final vText = await vProofs.searchText(vName);
  final vReading = readPaper(vText ?? '', pPapers.folders);
  vSpan.note(
    '${vText == null ? 'aucun texte' : '${vText.length} caractères'}, '
    'sorte ${vReading.kind?.name ?? 'non lue'}, mois ${vReading.period == null ? 'non lu' : 'lu'}, '
    'dossier ${vReading.folderId == null ? 'non lu' : 'lu'}, '
    'personne ${vReading.person == null ? 'non lue' : 'lue'}, '
    'coordonnées ${vReading.contact == null ? 'non lues' : 'lues'}',
  );
  if (!pContext.mounted) {
    await vProofs.remove(vName);

    return false;
  }
  final vPaper = await showDialog<Paper>(
    context: pContext,
    builder: (_) => _ImportDialog(
      id: vId,
      proof: vName,
      reading: vReading,
      textFound: vText != null,
      folders: pPapers.folders,
      now: pPapers.now,
      onCreateFolder: (pName) => folderForName(settings, pPapers, pName),
      onFillContact: settings == null
          ? null
          : (pName, pContact) => fillContact(settings, pPapers.newId, pName, pContact),
      willFillTax: settings != null,
    ),
  );
  if (vPaper == null) {
    vSpan.end('annulé par l\'utilisateur');
    await vProofs.remove(vName);

    return false;
  }
  noteDetail(
    'import',
    '#${vSpan.id} choix : sorte ${vPaper.kind == (vReading.kind ?? PaperKind.other) ? 'gardée' : 'changée'}, '
        'dossier ${vPaper.folderId == vReading.folderId ? 'gardé' : 'choisi ou changé'}',
  );
  final vSame = [
    for (final vOther in pPapers.papersFor(vPaper.folderId))
      if (vOther.kind == vPaper.kind && vOther.period == vPaper.period) vOther,
  ];
  if (vSame.isNotEmpty) {
    if (!pContext.mounted) {
      await vProofs.remove(vName);

      return false;
    }
    final vChoice = await _askDuplicate(pContext, vPaper);
    vSpan.note(
      'Doublon (${vSame.length}) : ${vChoice == null ? 'annulé' : (vChoice ? 'remplacé' : 'les deux gardés')}',
    );
    if (vChoice == null) {
      await vProofs.remove(vName);

      return false;
    }
    if (vChoice) {
      for (final vOld in vSame) {
        await pPapers.setPaperArchived(vOld.id, pArchived: true);
      }
    }
  }
  await pPapers.addPapers([vPaper]);
  final vUndo = <Future<void> Function()>[];
  final vFilled = settings == null
      ? const <PaperFill>{}
      : await fillFromPaper(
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
          pReading: vReading,
          pFolders: pPapers.folders,
        );
  vSpan.end(
    'papier rangé : ${vPaper.kind.name}'
    '${vFilled.isEmpty ? '' : ', repris : ${vFilled.map((pFill) => pFill.name).join(', ')}'}',
  );
  final vFolder = pPapers.folders.firstWhere((pFolder) => pFolder.id == vPaper.folderId);
  vMessenger.showSnackBar(
    SnackBar(
      content: Text([vTexts.importDone(vFolder.name), ..._filledTexts(vTexts, vFilled)].join('\n')),
      action: vUndo.isNotEmpty
          ? SnackBarAction(
              key: const Key('import-undo-fill'),
              label: vTexts.importUndoFill,
              onPressed: () => fireAndLog('annulation du remplissage', runUndo(vUndo)),
            )
          : SnackBarAction(
              key: const Key('import-another'),
              label: vTexts.importAnother,
              onPressed: () {
                if (pContext.mounted) {
                  fireAndLog('import suivant', importPaper(pContext, pPapers, settings: settings));
                }
              },
            ),
    ),
  );

  return true;
}

/// Un papier identique est déjà rangé : vrai pour remplacer l'ancien, faux pour garder les deux,
/// null pour renoncer.
Future<bool?> _askDuplicate(BuildContext pContext, Paper pPaper) {
  final vTexts = AppLocalizations.of(pContext);
  final vLocale = Localizations.localeOf(pContext).languageCode;

  return showDialog<bool>(
    context: pContext,
    builder: (pDialog) => AlertDialog(
      title: Text(vTexts.importDuplicateTitle),
      content: Text(
        vTexts.importDuplicateBody(
          paperKindLabel(vTexts, pPaper.kind),
          periodText(vLocale, pPaper.period, pPaper.kind.cadence),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('dup-cancel'),
          onPressed: () => Navigator.pop(pDialog),
          child: Text(vTexts.cancel),
        ),
        TextButton(
          key: const Key('dup-keep'),
          onPressed: () => Navigator.pop(pDialog, false),
          child: Text(vTexts.importDuplicateKeep),
        ),
        FilledButton(
          key: const Key('dup-replace'),
          onPressed: () => Navigator.pop(pDialog, true),
          child: Text(vTexts.importDuplicateReplace),
        ),
      ],
    ),
  );
}

/// Ce qui a été lu, à confirmer ou corriger : le dossier, la sorte et le mois.
class _ImportDialog extends StatefulWidget {
  const _ImportDialog({
    required this.id,
    required this.proof,
    required this.reading,
    required this.textFound,
    required this.folders,
    required this.now,
    this.onCreateFolder,
    this.onFillContact,
    this.willFillTax = false,
  });

  /// L'avis d'impôt lu sera repris dans le suivi des avis : le dialogue le montre.
  final bool willFillTax;

  /// Crée le dossier d'une personne lue sur le papier ; sans lui, pas de proposition.
  final Future<PaperFolder> Function(String pName)? onCreateFolder;

  /// Remplit ou crée la fiche contact de la personne avec ce qui est lu ; sans lui, rien n'est proposé.
  final Future<void> Function(String pName, PaperContact pContact)? onFillContact;

  final String id;
  final String proof;
  final PaperReading reading;
  final bool textFound;
  final List<PaperFolder> folders;
  final DateTime now;

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  late String? _folder = widget.reading.folderId;
  late final List<PaperFolder> _folders = [...widget.folders];
  bool _contactDone = false;

  /// Personne dont on remplit la fiche : celle lue sur le papier, sinon le dossier choisi.
  String? get _contactName {
    if (widget.reading.person != null && _folder == null) {
      return widget.reading.person;
    }
    for (final vFolder in _folders) {
      if (vFolder.id == _folder) {
        return vFolder.name;
      }
    }

    return widget.reading.person;
  }

  var _saving = false;

  /// Le dossier est choisi, ou il se crée au nom lu sur le papier : rien à toucher avant de ranger.
  bool get _canSave =>
      _folder != null || (widget.reading.person != null && widget.onCreateFolder != null);

  /// Range le papier : crée le dossier de la personne lue et remplit sa fiche contact si ce n'est
  /// pas déjà fait, pour que l'import ne demande aucune saisie de plus.
  Future<void> _save() async {
    setState(() => _saving = true);
    if (_folder == null) {
      final vCreated = await widget.onCreateFolder!(widget.reading.person!);
      _folders.add(vCreated);
      _folder = vCreated.id;
    }
    final vName = _contactName;
    final vContact = widget.reading.contact;
    if (!_contactDone && widget.onFillContact != null && vContact != null && vName != null) {
      await widget.onFillContact!(vName, vContact);
      _contactDone = true;
    }
    if (!mounted) {
      return;
    }
    Navigator.pop(
      context,
      Paper(
        id: widget.id,
        folderId: _folder!,
        kind: _kind,
        period: periodOf(_period, _kind.cadence),
        proof: widget.proof,
      ),
    );
  }

  late var _kind = widget.reading.kind ?? PaperKind.other;
  late var _period = widget.reading.period ?? DateTime(widget.now.year, widget.now.month);

  Future<void> _pickMonth() async {
    final vPicked = await showDatePicker(
      context: context,
      initialDate: _period,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (vPicked != null) {
      setState(() => _period = DateTime(vPicked.year, vPicked.month));
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();
    final vReading = widget.reading;
    final vHint = !widget.textFound
        ? vTexts.importNoText
        : vReading.isEmpty
        ? vTexts.importNothingFound
        : vTexts.importFound;

    return AlertDialog(
      title: Text(vTexts.importTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              vHint,
              key: const Key('import-hint'),
              style: Theme.of(pContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            // Un dossier créé change la liste : le champ repart de la valeur choisie
            KeyedSubtree(
              key: ValueKey(_folders.length),
              child: DropdownButtonFormField<String>(
                key: const Key('import-folder'),
                initialValue: _folder,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: vTexts.importFolder,
                  helperText: vReading.folderId == null ? vTexts.importChooseFolder : null,
                ),
                items: [
                  for (final vFolder in _folders)
                    DropdownMenuItem(value: vFolder.id, child: Text(vFolder.name)),
                ],
                onChanged: (pId) => setState(() => _folder = pId),
              ),
            ),
            if (_folder == null && vReading.person != null && widget.onCreateFolder != null)
              Align(
                alignment: Alignment.centerLeft,
                child: ActionChip(
                  key: const Key('import-new-folder'),
                  avatar: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                  label: Text(vTexts.importCreateFolder(vReading.person!)),
                  onPressed: () async {
                    final vFolder = await widget.onCreateFolder!(vReading.person!);
                    if (mounted) {
                      setState(() {
                        _folders.add(vFolder);
                        _folder = vFolder.id;
                      });
                    }
                  },
                ),
              ),
            if (widget.onFillContact != null && vReading.contact != null && _contactName != null)
              Align(
                alignment: Alignment.centerLeft,
                child: ActionChip(
                  key: const Key('import-fill-contact'),
                  avatar: Icon(
                    _contactDone ? Icons.check_circle_outline : Icons.contact_page_outlined,
                    size: 18,
                  ),
                  label: Text(vTexts.importFillContact(_contactName!)),
                  onPressed: _contactDone
                      ? null
                      : () async {
                          await widget.onFillContact!(_contactName!, vReading.contact!);
                          if (mounted) {
                            setState(() => _contactDone = true);
                          }
                        },
                ),
              ),
            if (widget.willFillTax && _kind == PaperKind.taxNotice && vReading.tax != null)
              if (_taxLine(vTexts, Localizations.localeOf(pContext).languageCode, vReading.tax!)
                  case final String vLine)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_fix_high_outlined, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(vLine, key: const Key('import-tax-line'))),
                    ],
                  ),
                ),
            if (widget.willFillTax)
              if (_fillLine(vTexts, vLocale, vReading, _kind) case final String vFill)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_fix_high_outlined, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(vFill, key: const Key('import-fill-line'))),
                    ],
                  ),
                ),
            DropdownButtonFormField<PaperKind>(
              key: const Key('import-kind'),
              initialValue: _kind,
              isExpanded: true,
              decoration: InputDecoration(labelText: vTexts.papersKindLabel),
              items: [
                for (final vKind in PaperKind.values)
                  DropdownMenuItem(value: vKind, child: Text(paperKindLabel(vTexts, vKind))),
              ],
              onChanged: (pKind) => setState(() => _kind = pKind ?? _kind),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                _kind.cadence == PaperCadence.monthly
                    ? DateFormat.yMMMM(vLocale).format(_period)
                    : '${_period.year}',
                key: const Key('import-period'),
              ),
              trailing: TextButton(onPressed: _pickMonth, child: Text(vTexts.pickDate)),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('import-save'),
          onPressed: _canSave && !_saving ? _save : null,
          child: Text(vTexts.importSave),
        ),
      ],
    );
  }
}

/// Le dialogue de confirmation d'un papier lu, pour qu'un import par lot puisse corriger une ligne.
Future<Paper?> askPaperImport(
  BuildContext pContext, {
  required String id,
  required String proof,
  required PaperReading reading,
  required bool textFound,
  required List<PaperFolder> folders,
  required DateTime now,
  Future<PaperFolder> Function(String pName)? onCreateFolder,
  Future<void> Function(String pName, PaperContact pContact)? onFillContact,
  bool willFillTax = false,
}) => showDialog<Paper>(
  context: pContext,
  builder: (_) => _ImportDialog(
    id: id,
    proof: proof,
    reading: reading,
    textFound: textFound,
    folders: folders,
    now: now,
    onCreateFolder: onCreateFolder,
    onFillContact: onFillContact,
    willFillTax: willFillTax,
  ),
);

/// Remplit la fiche contact de [pName] avec [pContact], ou la crée : rien de déjà saisi n'est écrasé.
Future<void> fillContact(
  SettingsController pSettings,
  String Function() pNewId,
  String pName,
  PaperContact pContact, {
  PersonRole pRole = PersonRole.other,
}) async {
  final vPerson = personNamed(pSettings.people, pName);
  await pSettings.setPerson(
    vPerson == null
        ? newPerson(pNewId(), pName, pContact, pRole: pRole)
        : completePerson(vPerson, pContact),
  );
}

/// Ce que l'avis d'impôt lu ajoutera au suivi, en une phrase ; null quand rien ne sera repris.
String? _taxLine(AppLocalizations pTexts, String pLanguage, TaxSheet pSheet) {
  final vIncome = taxSheetIncome(pSheet);
  if (pSheet.year != null && vIncome != null && pSheet.netTaxCents != null) {
    return pTexts.importTaxHistory(
      '${pSheet.year}',
      formatMoney(pSheet.netTaxCents!, pLanguage: pLanguage),
    );
  }
  if (pSheet.referenceIncomeCents != null) {
    return pTexts.importTaxReference(
      formatMoney(pSheet.referenceIncomeCents!, pLanguage: pLanguage),
    );
  }

  return null;
}

/// Une phrase par chose reprise toute seule à l'import.
List<String> _filledTexts(AppLocalizations pTexts, Set<PaperFill> pFilled) => [
  if (pFilled.contains(PaperFill.tax)) pTexts.importTaxDone,
  if (pFilled.contains(PaperFill.payslip)) pTexts.importPayslipDone,
  if (pFilled.contains(PaperFill.identity)) pTexts.importIdentityDone,
  if (pFilled.contains(PaperFill.invoice)) pTexts.importInvoiceDone,
  if (pFilled.contains(PaperFill.subscriptionContract)) pTexts.importSubscriptionContractDone,
  if (pFilled.contains(PaperFill.holding)) pTexts.importHoldingDone,
  if (pFilled.contains(PaperFill.holdingCosts)) pTexts.importHoldingCostsDone,
  if (pFilled.contains(PaperFill.bill)) pTexts.importBillDone,
  if (pFilled.contains(PaperFill.loan)) pTexts.importLoanDone,
  if (pFilled.contains(PaperFill.loanContract)) pTexts.importLoanContractDone,
  if (pFilled.contains(PaperFill.homeInsurance)) pTexts.importHomeInsuranceDone,
  if (pFilled.contains(PaperFill.settlement)) pTexts.importSettlementDone,
  if (pFilled.contains(PaperFill.productSheet)) pTexts.importProductSheetDone,
  if (pFilled.contains(PaperFill.contract)) pTexts.importContractDone,
  if (pFilled.contains(PaperFill.workContract)) pTexts.importWorkContractDone,
  if (pFilled.contains(PaperFill.car)) pTexts.importCarDone,
  if (pFilled.contains(PaperFill.savings)) pTexts.importSavingsDone,
  if (pFilled.contains(PaperFill.rentPayment)) pTexts.importRentPaymentDone,
  if (pFilled.contains(PaperFill.pension)) pTexts.importPensionDone,
  if (pFilled.contains(PaperFill.energyCheque)) pTexts.importEnergyChequeDone,
  if (pFilled.contains(PaperFill.billChecked)) pTexts.importBillCheckedDone,
  if (pFilled.contains(PaperFill.balanceChecked)) pTexts.importBalanceCheckedDone,
  if (pFilled.contains(PaperFill.statementDebits)) pTexts.importStatementDebitsDone,
  if (pFilled.contains(PaperFill.invoiceItem)) pTexts.importInvoiceItemDone,
  if (pFilled.contains(PaperFill.statementEmployer)) pTexts.importStatementEmployerDone,
  if (pFilled.contains(PaperFill.accountHolding)) pTexts.importAccountDone,
];

/// Ce qui sera repris tout seul d'un bulletin ou d'une pièce d'identité, annoncé avant de ranger.
String? _fillLine(AppLocalizations pTexts, String pLocale, PaperReading pReading, PaperKind pKind) {
  final vSlip = pReading.payslip;
  if (pKind == PaperKind.payslip && vSlip != null) {
    return pTexts.importPayslipLine(DateFormat.yMMMM(pLocale).format(vSlip.period));
  }
  final vDate = pReading.identity?.expires;
  if (pKind == PaperKind.identity && vDate != null) {
    return pTexts.importIdentityLine(DateFormat.yMMMd(pLocale).format(vDate));
  }

  return null;
}

/// Le titre de l'à-faire « payer » créé depuis un avis de taxe foncière : année et somme.
String billTitle(AppLocalizations pTexts, PropertyTaxBill pBill) {
  final vAmount = '${pBill.cents ~/ 100},${(pBill.cents % 100).toString().padLeft(2, '0')} €';

  return pBill.year == null
      ? pTexts.todoPropertyTax(vAmount)
      : pTexts.todoPropertyTaxYear(pBill.year.toString(), vAmount);
}

/// Le titre de l'à-faire créé depuis le solde d'un avis d'impôt : somme à payer ou remboursement
/// attendu, avec l'année quand elle est lue.
String settlementTitle(AppLocalizations pTexts, IncomeTaxSettlement pSettlement) {
  final vAmount =
      '${pSettlement.cents ~/ 100},${(pSettlement.cents % 100).toString().padLeft(2, '0')} €';
  final vYear = pSettlement.year?.toString() ?? '';
  if (pSettlement.refund) {
    return pTexts.todoTaxRefund(vYear, vAmount);
  }

  return pTexts.todoTaxToPay(vYear, vAmount);
}

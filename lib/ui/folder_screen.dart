import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/activity_log.dart';
import '../logic/fire_and_log.dart';
import '../logic/invoice_reader.dart';
import '../logic/money.dart';
import '../logic/paper_reader.dart';
import '../logic/paper_banks.dart';
import '../logic/paper_tree.dart';
import '../logic/papers.dart';
import '../logic/retention.dart';
import '../logic/statement_bank.dart';
import '../logic/statement_pdf.dart';
import '../logic/text_pdf.dart';
import '../net/pc_link.dart';
import '../state/paper_send.dart';
import '../state/papers_controller.dart';
import '../storage/file_sharer.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/weekly_send_store.dart';
import '../storage/proof_store.dart';
import 'letter_text.dart';
import 'letters_screen.dart';
import 'paper_text.dart';
import '../storage/pdf_pages.dart';
import 'pdf_viewer_screen.dart';
import 'bank_badge.dart';
import 'folder_heading.dart';
import 'paper_category_text.dart';
import 'paper_hub.dart';
import 'proof_viewer.dart';
import 'folder_send_all.dart';
import 'identity_section.dart';
import 'journal_sheet.dart';
import 'statements_screen.dart';
import 'loan_file_section.dart';
import 'tenant_file_section.dart';
import '../state/settings_controller.dart';
import 'bill_light.dart';
import 'energy_cheque_section.dart';
import '../state/items_controller.dart';
import 'plain_expansion.dart';

/// Un dossier : ce qui manque en tête, puis les choses à faire et les papiers attendus.
class FolderScreen extends StatelessWidget {
  const FolderScreen({
    super.key,
    required this.papers,
    required this.folderId,
    this.sharer = const SystemFileSharer(),
    this.rasterizer = rasterizeSystemPdf,
    this.items,
    this.settings,
    this.pcBridge,
    this.weeklySend,
    this.pcLink = const HttpPcLink(),
  });

  final PapersController papers;
  final FileSharer sharer;

  /// Dessine les pages d'un PDF pour la visionneuse ; remplacé dans les tests.
  final PdfPageRasterizer rasterizer;
  final String folderId;

  /// Pour analyser un relevé de compte rangé ici comme dans l'écran Relevés ; sans eux, il se lit
  /// comme une facture.
  final ItemsController? items;
  final SettingsController? settings;

  /// Pont PC et envoi hebdomadaire : s'ils sont là, chaque papier peut partir au PC, chiffré.
  final PcBridgeStore? pcBridge;
  final WeeklySendStore? weeklySend;
  final PcLink pcLink;

  Future<void> _export(BuildContext pContext, PaperFolder pFolder) async {
    final vTexts = AppLocalizations.of(pContext);
    final vLines = folderSummaryLines(vTexts, _locale(pContext), papers.data, folderId, papers.now);
    final vBytes = await buildTextPdf(pFolder.name, vLines);
    await sharer.shareBytes('dossier-${pFolder.id}.pdf', vBytes, pMime: 'application/pdf');
  }

  String _locale(BuildContext pContext) => Localizations.localeOf(pContext).languageCode;

  Future<DateTime?> _pickMonth(BuildContext pContext, DateTime pInitial) => showDatePicker(
    context: pContext,
    initialDate: pInitial,
    firstDate: DateTime(1990),
    lastDate: DateTime(pInitial.year + 5),
    initialDatePickerMode: DatePickerMode.year,
  );

  /// « Je l'ai » : choix de la photo, puis le papier est noté.
  Future<void> _have(BuildContext pContext, PaperKind pKind, DateTime pPeriod) async {
    final vTexts = AppLocalizations.of(pContext);
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vChoice = await showModalBottomSheet<(ProofSource?,)>(
      context: pContext,
      builder: (pSheet) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              key: const Key('have-camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(vTexts.papersTakePhoto),
              onTap: () => Navigator.pop(pSheet, (ProofSource.camera,)),
            ),
            ListTile(
              key: const Key('have-gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(vTexts.papersChoosePhoto),
              onTap: () => Navigator.pop(pSheet, (ProofSource.gallery,)),
            ),
            if (defaultTargetPlatform == TargetPlatform.android)
              ListTile(
                key: const Key('have-scan'),
                leading: const Icon(Icons.document_scanner_outlined),
                title: Text(vTexts.proofScan),
                onTap: () => Navigator.pop(pSheet, (ProofSource.scan,)),
              ),
            ListTile(
              key: const Key('have-pdf'),
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: Text(vTexts.papersPdf),
              onTap: () => Navigator.pop(pSheet, (ProofSource.pdf,)),
            ),
            ListTile(
              key: const Key('have-nophoto'),
              leading: const Icon(Icons.check),
              title: Text(vTexts.papersNoPhoto),
              onTap: () => Navigator.pop(pSheet, (null,)),
            ),
          ],
        ),
      ),
    );
    if (vChoice == null) {
      return;
    }
    final vPhoto = await papers.addPaper(folderId, pKind, pPeriod, pSource: vChoice.$1);
    if (!vPhoto) {
      vMessenger.showSnackBar(SnackBar(content: Text(vTexts.papersPhotoSkipped)));
    }
  }

  Future<void> _addRule(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    var vKind = PaperKind.payslip;
    var vFrom = DateTime(papers.now.year);
    DateTime? vTo;
    final vSaved = await showDialog<bool>(
      context: pContext,
      builder: (pDialog) => StatefulBuilder(
        builder: (pBuilder, pSet) => AlertDialog(
          title: Text(vTexts.papersAddRule),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<PaperKind>(
                key: const Key('rule-kind'),
                initialValue: vKind,
                decoration: InputDecoration(labelText: vTexts.papersKindLabel),
                items: [
                  for (final vValue in PaperKind.values)
                    DropdownMenuItem(value: vValue, child: Text(paperKindLabel(vTexts, vValue))),
                ],
                onChanged: (pValue) => pSet(() => vKind = pValue ?? vKind),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                key: const Key('rule-from'),
                onPressed: () async {
                  final vPicked = await _pickMonth(pContext, vFrom);
                  if (vPicked != null) {
                    pSet(() => vFrom = vPicked);
                  }
                },
                child: Text(
                  '${vTexts.papersSince} : ${periodText(_locale(pContext), vFrom, vKind.cadence)}',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('rule-to'),
                onPressed: () async {
                  final vPicked = await _pickMonth(pContext, vTo ?? papers.now);
                  if (vPicked != null) {
                    pSet(() => vTo = vPicked);
                  }
                },
                child: Text(
                  vTo == null
                      ? vTexts.papersUntilNow
                      : '${vTexts.papersUntil} : '
                            '${periodText(_locale(pContext), vTo!, vKind.cadence)}',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(pDialog, false),
              child: Text(vTexts.papersCancel),
            ),
            FilledButton(
              key: const Key('rule-save'),
              onPressed: () => Navigator.pop(pDialog, true),
              child: Text(vTexts.papersSave),
            ),
          ],
        ),
      ),
    );
    if (vSaved ?? false) {
      await papers.addRule(folderId, vKind, vFrom, pTo: vTo);
    }
  }

  String _stageLabel(AppLocalizations pTexts, TodoStage pStage) => todoStageLabel(pTexts, pStage);

  String _stageText(BuildContext pContext, AppLocalizations pTexts, PaperTodo pTodo) {
    final vDays = pTodo.daysSinceSent(papers.now);
    final vLabel = _stageLabel(pTexts, pTodo.stage);

    return vDays == null ? vLabel : pTexts.todoStageSince(vLabel, vDays);
  }

  Future<void> _journal(BuildContext pContext, String pTodoId) => showModalBottomSheet<void>(
    context: pContext,
    isScrollControlled: true,
    builder: (_) => JournalSheet(papers: papers, todoId: pTodoId),
  );

  Future<void> _addTodo(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    final vController = TextEditingController();
    var vKind = TodoKind.ask;
    DateTime? vDue;
    final vSaved = await showDialog<bool>(
      context: pContext,
      builder: (pDialog) => StatefulBuilder(
        builder: (pBuilder, pSet) => AlertDialog(
          title: Text(vTexts.papersAddTodo),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<TodoKind>(
                key: const Key('todo-kind'),
                initialValue: vKind,
                decoration: InputDecoration(labelText: vTexts.papersKindLabel),
                items: [
                  for (final vValue in TodoKind.values)
                    DropdownMenuItem(value: vValue, child: Text(todoKindLabel(vTexts, vValue))),
                ],
                onChanged: (pValue) => pSet(() => vKind = pValue ?? vKind),
              ),
              TextField(
                key: const Key('todo-title'),
                controller: vController,
                decoration: InputDecoration(labelText: vTexts.papersTodoText),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                key: const Key('todo-due'),
                onPressed: () async {
                  final vPicked = await showDatePicker(
                    context: pContext,
                    initialDate: vDue ?? papers.now,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(papers.now.year + 5),
                  );
                  if (vPicked != null) {
                    pSet(() => vDue = vPicked);
                  }
                },
                child: Text(
                  vDue == null
                      ? vTexts.papersDue
                      : MaterialLocalizations.of(pContext).formatMediumDate(vDue!),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(pDialog, false),
              child: Text(vTexts.papersCancel),
            ),
            FilledButton(
              key: const Key('todo-save'),
              onPressed: () => Navigator.pop(pDialog, true),
              child: Text(vTexts.papersSave),
            ),
          ],
        ),
      ),
    );
    if ((vSaved ?? false) && vController.text.trim().isNotEmpty) {
      await papers.addTodo(folderId, vKind, vController.text, pDue: vDue);
    }
  }

  Future<void> _deleteFolder(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    final vNavigator = Navigator.of(pContext);
    final vOk = await showDialog<bool>(
      context: pContext,
      builder: (pDialog) => AlertDialog(
        content: Text(vTexts.papersDeleteFolderAsk),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(pDialog, false),
            child: Text(vTexts.papersCancel),
          ),
          FilledButton(
            key: const Key('folder-delete-ok'),
            onPressed: () => Navigator.pop(pDialog, true),
            child: Text(vTexts.papersDeleteFolder),
          ),
        ],
      ),
    );
    if (vOk ?? false) {
      await papers.removeFolder(folderId);
      vNavigator.pop();
    }
  }

  /// Envoie le fichier du papier au PC, chiffré pour la clé de l'envoi hebdomadaire.
  Future<void> _sendToPc(BuildContext pContext, Paper pPaper) async {
    final vTexts = AppLocalizations.of(pContext);
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vResult = await sendPaperToPc(
      pProofName: pPaper.proof!,
      pFileName: paperFileName(vTexts, pPaper),
      pFolders: paperFolders(vTexts, pPaper),
      pProofs: papers.proofs!,
      pWeekly: weeklySend!,
      pBridgeStore: pcBridge!,
      pLink: pcLink,
      pNow: papers.now,
    );
    vMessenger.showSnackBar(
      SnackBar(
        content: Text(switch (vResult) {
          PaperSendResult.sent => vTexts.papersSentPc,
          PaperSendResult.noKey => vTexts.papersSendNoKey,
          PaperSendResult.missing => vTexts.proofMissing,
          PaperSendResult.noBridge || PaperSendResult.failed => vTexts.papersSendFailed,
        }),
      ),
    );
  }

  /// Ouvre le fichier d'un papier : une photo en grand, un PDF dans l'appli que l'utilisateur
  /// choisit.
  Future<void> _open(BuildContext pContext, Paper pPaper) async {
    final vTexts = AppLocalizations.of(pContext);
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vNavigator = Navigator.of(pContext);
    final vName = pPaper.proof;
    final vStore = papers.proofs;
    if (vName == null || vStore == null) {
      return;
    }
    if (!isPdfProof(vName)) {
      final vImage = vStore.image(vName);
      if (vImage == null) {
        vMessenger.showSnackBar(SnackBar(content: Text(vTexts.proofMissing)));

        return;
      }
      await vNavigator.push(MaterialPageRoute<void>(builder: (_) => ProofViewer(image: vImage)));

      return;
    }
    final vBytes = await vStore.read(vName);
    noteActivity(
      'papiers',
      'Ouverture d\'un PDF : ${vBytes == null ? 'fichier absent' : '${vBytes.length} octets'}',
    );
    if (vBytes == null) {
      vMessenger.showSnackBar(SnackBar(content: Text(vTexts.proofMissing)));

      return;
    }
    await vNavigator.push(
      MaterialPageRoute<void>(
        builder: (_) => PdfViewerScreen(
          bytes: vBytes,
          rasterize: rasterizer,
          onShare: () => sharer.shareBytes(vName, vBytes, pMime: 'application/pdf'),
        ),
      ),
    );
  }

  /// Supprime un papier et son fichier, après confirmation.
  Future<void> _deletePaper(BuildContext pContext, Paper pPaper) async {
    final vTexts = AppLocalizations.of(pContext);
    final vOk = await showDialog<bool>(
      context: pContext,
      builder: (pDialog) => AlertDialog(
        content: Text(vTexts.papersDeletePaperAsk),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(pDialog, false),
            child: Text(vTexts.papersCancel),
          ),
          FilledButton(
            key: const Key('paper-delete-ok'),
            onPressed: () => Navigator.pop(pDialog, true),
            child: Text(vTexts.papersDeletePaper),
          ),
        ],
      ),
    );
    noteActivity(
      'papiers',
      'Suppression d\'un papier : ${(vOk ?? false) ? 'confirmée' : 'annulée'}',
    );
    if (vOk ?? false) {
      await papers.removePaper(pPaper.id);
    }
  }

  /// Lit sur le téléphone le fichier d'un papier rangé et montre ce qu'on y a compris : sorte,
  /// mois, dossier, jour, montant et émetteur. Rien n'est appliqué ni enregistré. Un relevé de
  /// compte s'ouvre dans l'analyse des relevés.
  Future<void> _read(BuildContext pContext, Paper pPaper) async {
    final vTexts = AppLocalizations.of(pContext);
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vNavigator = Navigator.of(pContext);
    final vLanguage = _locale(pContext);
    final vName = pPaper.proof;
    final vPdf = vName != null && isPdfProof(vName);
    final vText = vName == null ? null : await papers.proofs?.searchText(vName);
    final vBlank = vText == null || vText.trim().isEmpty;
    // Un relevé rangé comme tel s'analyse même quand son texte ne se lit pas ici
    if (vBlank && !(vPdf && pPaper.kind == PaperKind.bankStatement)) {
      vMessenger.showSnackBar(
        SnackBar(content: Text(vPdf ? vTexts.invoiceNothingPdf : vTexts.invoiceNothing)),
      );

      return;
    }
    final vReading = readPaper(vText ?? '', papers.folders);
    noteActivity(
      'lecture',
      'Lire un papier ${vPdf ? 'PDF' : 'photo'} : ${vBlank ? 'aucun texte' : '${vText.length} caractères'}, '
          'sorte lue ${vReading.kind?.name ?? 'aucune'} (rangée ${pPaper.kind.name})',
      pLevel: vBlank ? LogLevel.warning : LogLevel.info,
    );
    final vIsStatement =
        pPaper.kind == PaperKind.bankStatement ||
        vReading.kind == PaperKind.bankStatement ||
        isLayoutStatement(vText ?? '');
    // Un relevé de compte s'analyse comme dans l'écran Relevés : familles de dépenses, paiements
    // qui reviennent, budgets
    if (vPdf && vIsStatement) {
      final vItems = items;
      final vBytes = await papers.proofs?.read(vName);
      if (!pContext.mounted) {
        return;
      }
      if (vItems != null && vBytes != null) {
        await vNavigator.push(
          MaterialPageRoute<void>(
            builder: (_) => StatementsScreen(
              items: vItems,
              settings: settings,
              initialBytes: vBytes,
              collapseDetail: true,
            ),
          ),
        );

        return;
      }
      vMessenger.showSnackBar(SnackBar(content: Text(vTexts.statementOpenFromStatements)));
    }
    final vGuess = readInvoice(vText ?? '', papers.now);
    if (vReading.isEmpty && vGuess.isEmpty) {
      vMessenger.showSnackBar(
        SnackBar(content: Text(vPdf ? vTexts.invoiceNothingPdf : vTexts.invoiceNothing)),
      );

      return;
    }
    if (!pContext.mounted) {
      return;
    }
    final vFolder = vReading.folderId == null ? null : papers.folderById(vReading.folderId!);
    await showDialog<void>(
      context: pContext,
      builder: (pDialog) => AlertDialog(
        title: Text(vTexts.invoiceTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (vReading.kind case final PaperKind vKind)
              Text(vTexts.paperReadKind(paperKindLabel(vTexts, vKind))),
            if (vReading.period case final DateTime vPeriod)
              Text(
                vTexts.paperReadMonth(
                  periodText(vLanguage, vPeriod, vReading.kind?.cadence ?? PaperCadence.monthly),
                ),
              ),
            if (vFolder != null) Text(vTexts.paperReadFolder(vFolder.name)),
            if (vGuess.date case final DateTime vDate)
              Text(vTexts.invoiceDate(DateFormat.yMMMMd(vLanguage).format(vDate))),
            if (vGuess.amountCents case final int vAmount)
              Text(vTexts.invoiceAmount(formatMoney(vAmount, pLanguage: vLanguage))),
            if (vGuess.vendor case final String vVendor) Text(vTexts.invoiceVendor(vVendor)),
            if (vReading.kind != null && vReading.kind != pPaper.kind) ...[
              const SizedBox(height: 8),
              Text(
                vTexts.paperReadDiffers(
                  paperKindLabel(vTexts, pPaper.kind),
                  paperKindLabel(vTexts, vReading.kind!),
                ),
                key: const Key('paper-read-differs'),
              ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            key: const Key('paper-read-close'),
            onPressed: () => Navigator.pop(pDialog),
            child: Text(vTexts.papersClose),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return ListenableBuilder(
      listenable: papers,
      builder: (pBuilder, _) {
        final vFolder = papers.folderById(folderId);
        if (vFolder == null) {
          return const Scaffold();
        }
        // Les relevés sans banque la cherchent dans leur texte, une fois chacun par séance
        if (papers
            .papersFor(folderId)
            .any((pPaper) => pPaper.kind == PaperKind.bankStatement && pPaper.bank == null)) {
          fireAndLog('banque des relevés', Future.microtask(() => papers.detectBanks(folderId)));
        }
        final vMissing = papers.missingFor(folderId);
        final vTodos = papers.todosFor(folderId);
        final vRules = papers.rulesFor(folderId);
        final vByKind = <PaperKind, List<MissingPaper>>{};
        for (final vItem in vMissing) {
          vByKind.putIfAbsent(vItem.rule.kind, () => []).add(vItem);
        }
        final vLocale = _locale(pContext);

        return Scaffold(
          appBar: AppBar(
            title: Text(vFolder.name),
            actions: [
              IconButton(
                key: const Key('folder-export'),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                tooltip: vTexts.folderExport,
                onPressed: () => _export(pContext, vFolder),
              ),
              if (pcBridge != null && weeklySend != null)
                IconButton(
                  key: const Key('folder-send-pc'),
                  icon: const Icon(Icons.computer_outlined),
                  tooltip: vTexts.papersSendFolder,
                  onPressed: () => sendFolderToPc(
                    pContext,
                    pPapers: papers,
                    pFolderId: folderId,
                    pBridge: pcBridge!,
                    pWeekly: weeklySend!,
                    pLink: pcLink,
                  ),
                ),
              IconButton(
                key: const Key('folder-delete'),
                icon: const Icon(Icons.delete_outline),
                tooltip: vTexts.papersDeleteFolder,
                onPressed: () => _deleteFolder(pContext),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              FolderHeading(vTexts.papersMissingTitle),
              if (vByKind.isEmpty)
                ListTile(
                  leading: const Icon(Icons.check_circle_outline),
                  title: Text(vTexts.papersAllGood),
                ),
              for (final vEntry in vByKind.entries)
                PlainExpansion(
                  tileKey: Key('missing-${vEntry.key.name}'),
                  icon: Icons.report_gmailerrorred_outlined,
                  initiallyExpanded: vEntry.value.length <= 6,
                  title: vTexts.papersMissingKind(
                    paperKindLabel(vTexts, vEntry.key),
                    vEntry.value.length,
                  ),
                  children: [
                    for (final vItem in vEntry.value)
                      ListTile(
                        dense: true,
                        title: Text(periodText(vLocale, vItem.period, vItem.rule.effectiveCadence)),
                        trailing: TextButton(
                          key: Key(
                            'have-${vEntry.key.name}-${vItem.period.year}-${vItem.period.month}',
                          ),
                          onPressed: () => _have(pContext, vItem.rule.kind, vItem.period),
                          child: Text(vTexts.papersHaveIt),
                        ),
                      ),
                  ],
                ),
              FolderHeading(vTexts.papersTodoTitle),
              if (vTodos.isEmpty) ListTile(dense: true, title: Text(vTexts.papersTodoEmpty)),
              for (final vTodo in vTodos)
                CheckboxListTile(
                  key: Key('todo-${vTodo.id}'),
                  value: vTodo.done,
                  onChanged: (_) => papers.setTodoDone(vTodo.id, pDone: true),
                  title: Text(vTodo.title),
                  subtitle: Text(
                    [
                      vTodo.due == null
                          ? todoKindLabel(vTexts, vTodo.kind)
                          : '${todoKindLabel(vTexts, vTodo.kind)}, '
                                '${MaterialLocalizations.of(pContext).formatMediumDate(vTodo.due!)}',
                      if (vTodo.stage != TodoStage.todo) _stageText(pContext, vTexts, vTodo),
                    ].join('\n'),
                  ),
                  isThreeLine: vTodo.stage != TodoStage.todo,
                  secondary: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: Key('todo-journal-${vTodo.id}'),
                        tooltip: vTexts.todoJournal,
                        icon: Badge(
                          isLabelVisible: vTodo.notes.isNotEmpty,
                          label: Text('${vTodo.notes.length}'),
                          child: const Icon(Icons.history_edu_outlined),
                        ),
                        onPressed: () => _journal(pContext, vTodo.id),
                      ),
                      if (vTodo.stage != TodoStage.todo)
                        IconButton(
                          key: Key('todo-followup-${vTodo.id}'),
                          tooltip: vTexts.todoFollowUp,
                          icon: const Icon(Icons.mark_email_unread_outlined),
                          onPressed: () => Navigator.of(pContext).push(
                            MaterialPageRoute<void>(
                              builder: (_) => LettersScreen(
                                today: papers.now,
                                initialKind: LetterKind.followUp,
                                initialDetail: vTodo.title,
                                initialDate: vTodo.sentOn,
                              ),
                            ),
                          ),
                        ),
                      PopupMenuButton<TodoStage>(
                        key: Key('todo-stage-${vTodo.id}'),
                        tooltip: vTexts.todoStageMenu,
                        icon: const Icon(Icons.outbox_outlined),
                        onSelected: (pStage) => papers.setTodoStage(vTodo.id, pStage),
                        itemBuilder: (_) => [
                          for (final vStage in TodoStage.values)
                            PopupMenuItem(
                              key: Key('todo-stage-${vStage.name}'),
                              value: vStage,
                              child: Text(_stageLabel(vTexts, vStage)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              TextButton.icon(
                key: const Key('add-todo'),
                onPressed: () => _addTodo(pContext),
                icon: const Icon(Icons.add),
                label: Text(vTexts.papersAddTodo),
              ),
              FolderHeading(vTexts.papersRulesTitle),
              if (vRules.isEmpty) ListTile(dense: true, title: Text(vTexts.papersRulesEmpty)),
              for (final vRule in vRules)
                ListTile(
                  dense: true,
                  title: Text(_ruleText(vTexts, vLocale, vRule)),
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => papers.removeRule(vRule.id),
                  ),
                ),
              TextButton.icon(
                key: const Key('add-rule'),
                onPressed: () => _addRule(pContext),
                icon: const Icon(Icons.add),
                label: Text(vTexts.papersAddRule),
              ),
              for (final vGroup in groupPapersByBank(papers.papersFor(folderId))) ...[
                if (vGroup.bank == null)
                  PaperHub(
                    papers: vGroup.papers,
                    controller: papers,
                    folderId: folderId,
                    missing: {for (final vKind in vByKind.keys) paperCategory(vKind)},
                    tile: (pPaper) => _paperTile(
                      pContext,
                      vTexts,
                      vLocale,
                      pPaper,
                      pDuplicate: _duplicates(vGroup).contains(pPaper.id),
                    ),
                  )
                else ...[
                  FolderHeading(
                    vTexts.papersBankGroup(_bankTitle(vTexts, vGroup), vGroup.papers.length),
                    key: Key('bank-group-${vGroup.bank?.id ?? 'other'}-${vGroup.account}'),
                    bank: vGroup.bank,
                  ),
                  ..._statementAlerts(vTexts, vLocale, vGroup),
                  for (final vPaper in vGroup.papers)
                    _paperTile(
                      pContext,
                      vTexts,
                      vLocale,
                      vPaper,
                      pDuplicate: _duplicates(vGroup).contains(vPaper.id),
                    ),
                ],
              ],
              TenantFileSection(papers: papers.papersFor(folderId), now: papers.now),
              LoanFileSection(papers: papers.papersFor(folderId), now: papers.now),
              if (settings case final SettingsController vSettings)
                EnergyChequeSection(settings: vSettings, papers: papers.papersFor(folderId)),
              if (papers.archivedFor(folderId).isNotEmpty)
                PlainExpansion(
                  tileKey: const Key('papers-archived'),
                  icon: Icons.inventory_2_outlined,
                  title: vTexts.papersArchived(papers.archivedFor(folderId).length),
                  children: [
                    for (final vPaper in papers.archivedFor(folderId))
                      ListTile(
                        key: Key('paper-archived-${vPaper.id}'),
                        dense: true,
                        title: Text(
                          '${paperKindLabel(vTexts, vPaper.kind)} '
                          '${periodText(vLocale, vPaper.period, vPaper.kind.cadence)}',
                        ),
                        trailing: IconButton(
                          key: Key('paper-restore-${vPaper.id}'),
                          icon: const Icon(Icons.unarchive_outlined),
                          tooltip: vTexts.papersRestore,
                          onPressed: () => papers.setPaperArchived(vPaper.id, pArchived: false),
                        ),
                      ),
                  ],
                ),
              FolderHeading(vTexts.identityTitle),
              IdentitySection(papers: papers, folderId: folderId),
            ],
          ),
        );
      },
    );
  }

  /// Une ligne de papier : son nom et son mois, l'œil, la lecture, la banque d'un relevé et la
  /// corbeille.
  Widget _paperTile(
    BuildContext pContext,
    AppLocalizations pTexts,
    String pLocale,
    Paper pPaper, {
    bool pDuplicate = false,
  }) {
    final vNote = _paperSubtitle(pTexts, pPaper, pDuplicate: pDuplicate);

    // Les boutons passent sous le titre : à droite, six boutons ne laissaient que deux lettres au
    // nom du papier, écrit alors sur autant de lignes.
    return ListTile(
      key: Key('paper-${pPaper.id}'),
      dense: true,
      leading: billLight(pTexts, pPaper, settings),
      title: Text(
        '${paperKindLabel(pTexts, pPaper.kind)} ${periodText(pLocale, pPaper.period, pPaper.kind.cadence)}',
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ?vNote,
          Wrap(
            children: [
              if (pPaper.kind == PaperKind.bankStatement)
                IconButton(
                  key: Key('paper-bank-${pPaper.id}'),
                  icon: const Icon(Icons.account_balance_outlined),
                  tooltip: pTexts.papersBankChoose,
                  onPressed: () => _chooseBank(pContext, pPaper),
                ),
              if (pPaper.kind == PaperKind.bankStatement)
                IconButton(
                  key: Key('paper-account-${pPaper.id}'),
                  icon: const Icon(Icons.edit_note_outlined),
                  tooltip: pTexts.papersAccountTitle,
                  onPressed: () => _nameAccount(pContext, pPaper),
                ),
              if (pPaper.proof != null && papers.proofs != null) ...[
                IconButton(
                  key: Key('paper-open-${pPaper.id}'),
                  icon: const Icon(Icons.visibility_outlined),
                  tooltip: pTexts.papersOpenPaper,
                  onPressed: () => _open(pContext, pPaper),
                ),
                if (pcBridge != null && weeklySend != null)
                  IconButton(
                    key: Key('paper-send-${pPaper.id}'),
                    icon: const Icon(Icons.computer_outlined),
                    tooltip: pTexts.papersSendPc,
                    onPressed: () => _sendToPc(pContext, pPaper),
                  ),
                IconButton(
                  key: Key('paper-read-${pPaper.id}'),
                  icon: const Icon(Icons.find_in_page_outlined),
                  tooltip: pTexts.papersRead,
                  onPressed: () => _read(pContext, pPaper),
                ),
              ],
              IconButton(
                key: Key('paper-delete-${pPaper.id}'),
                icon: const Icon(Icons.delete_outline),
                tooltip: pTexts.papersDeletePaper,
                onPressed: () => _deletePaper(pContext, pPaper),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _bankTitle(AppLocalizations pTexts, PaperGroup pGroup) {
    final vName = pGroup.bank == StatementBank.unknown
        ? pTexts.papersBankUnknown
        : pGroup.bank!.label;

    return pGroup.account.isEmpty ? vName : '$vName · ${pGroup.account}';
  }

  Set<String> _duplicates(PaperGroup pGroup) =>
      pGroup.bank == null ? duplicatePaperIds(pGroup.papers) : duplicateStatementIds(pGroup.papers);

  /// Alerte sous le titre d'une banque : les mois sans relevé, jusqu'à six.
  List<Widget> _statementAlerts(AppLocalizations pTexts, String pLocale, PaperGroup pGroup) {
    final vMissing = missingStatementMonths(pGroup.papers, papers.now);
    if (vMissing.isEmpty || pGroup.bank == StatementBank.unknown) {
      return const [];
    }
    final vShown = vMissing.reversed.take(6).toList().reversed;
    final vText = [
      for (final vMonth in vShown) periodText(pLocale, vMonth, PaperCadence.monthly),
      if (vMissing.length > 6) '…',
    ].join(', ');

    return [
      ListTile(
        key: Key('bank-missing-${pGroup.bank!.id}-${pGroup.account}'),
        dense: true,
        leading: const Icon(Icons.warning_amber_outlined),
        title: Text(pTexts.papersBankMissing(vText)),
      ),
    ];
  }

  /// Nom du compte d'un relevé, pour distinguer deux comptes de la même banque.
  Future<void> _nameAccount(BuildContext pContext, Paper pPaper) async {
    final vTexts = AppLocalizations.of(pContext);
    final vField = TextEditingController(text: pPaper.account ?? '');
    final vName = await showDialog<String>(
      context: pContext,
      builder: (pDialog) => AlertDialog(
        title: Text(vTexts.papersAccountTitle),
        content: TextField(
          key: const Key('account-name'),
          controller: vField,
          autofocus: true,
          decoration: InputDecoration(hintText: vTexts.papersAccountHint),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(pDialog).pop(), child: Text(vTexts.cancel)),
          FilledButton(
            key: const Key('account-save'),
            onPressed: () => Navigator.of(pDialog).pop(vField.text),
            child: Text(vTexts.save),
          ),
        ],
      ),
    );
    if (vName != null) {
      await papers.setPaperAccount(pPaper.id, vName);
    }
  }

  /// Choix de la banque d'un relevé, quand elle n'est pas reconnue ou qu'elle est fausse.
  Future<void> _chooseBank(BuildContext pContext, Paper pPaper) async {
    final vTexts = AppLocalizations.of(pContext);
    final vBank = await showDialog<StatementBank>(
      context: pContext,
      builder: (pDialog) => SimpleDialog(
        title: Text(vTexts.papersBankChoose),
        children: [
          for (final vOne in StatementBank.values)
            SimpleDialogOption(
              key: Key('bank-choice-${vOne.id}'),
              onPressed: () => Navigator.of(pDialog).pop(vOne),
              child: Row(
                children: [
                  BankBadge(bank: vOne, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      vOne == StatementBank.unknown ? vTexts.papersBankUnknown : vOne.label,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    if (vBank != null) {
      await papers.setPaperBank(pPaper.id, vBank);
    }
  }

  /// Sous le papier : l'absence de fichier et la durée de conservation, quand il y en a une.
  Widget? _paperSubtitle(AppLocalizations pTexts, Paper pPaper, {bool pDuplicate = false}) {
    final vLast = keepUntil(pPaper);
    if (pPaper.proof != null && vLast == null && !pDuplicate) {
      return null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (pPaper.proof == null) Text(pTexts.papersNoFile),
        if (pDuplicate)
          Text(
            pPaper.kind == PaperKind.bankStatement
                ? pTexts.papersBankDuplicate
                : pTexts.papersDuplicate,
            key: Key('paper-duplicate-${pPaper.id}'),
          ),
        if (vLast != null)
          Text(
            isPastRetention(pPaper, papers.now)
                ? pTexts.papersKeepExpired
                : pTexts.papersKeepUntil(vLast.year),
            key: Key('paper-keep-${pPaper.id}'),
          ),
      ],
    );
  }

  String _ruleText(AppLocalizations pTexts, String pLocale, PaperRule pRule) {
    final vKind = paperKindLabel(pTexts, pRule.kind);
    final vFrom = periodText(pLocale, pRule.from, pRule.effectiveCadence);

    return pRule.to == null
        ? pTexts.papersRuleRange(vKind, vFrom)
        : pTexts.papersRuleRangeTo(
            vKind,
            vFrom,
            periodText(pLocale, pRule.to!, pRule.effectiveCadence),
          );
  }
}

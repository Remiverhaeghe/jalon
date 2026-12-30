import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/activity_log.dart';
import '../logic/fire_and_log.dart';
import '../logic/income_forecast.dart';
import '../logic/key_figures.dart';
import '../logic/money.dart';
import '../logic/pdf_failure.dart';
import '../logic/secret_box.dart';
import '../logic/papers.dart';
import '../logic/budget_alert.dart';
import '../logic/statement.dart';
import '../logic/statement_accounts.dart';
import '../logic/statement_bank.dart';
import '../logic/statement_csv.dart';
import '../logic/statement_item.dart';
import '../logic/statement_pack.dart';
import '../logic/statement_read.dart';
import '../logic/weekly_send.dart';
import '../logic/statement_pdf.dart';
import '../logic/statement_shape.dart';
import '../logic/statement_recurring.dart';
import '../logic/statement_review.dart';
import '../logic/cash_flow.dart';
import '../logic/overdraft.dart';
import '../logic/statement_sorting.dart';
import '../logic/statement_transfers.dart';
import '../net/pc_link.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../state/statements_lock_store.dart';
import '../storage/file_sharer.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/pdf_ocr.dart';
import '../storage/pdf_text.dart';
import '../storage/text_clipboard.dart';
import 'key_tiles.dart';
import 'letters_screen.dart';
import 'pc_box_picker.dart';
import 'pc_bridge_dialog.dart';
import '../logic/statement_indicators.dart';
import '../logic/statement_insights.dart';
import 'category_donut.dart';
import 'statements_accounts_section.dart';
import 'statements_indicators_row.dart';
import 'statements_advice_sections.dart';
import 'statements_money_sections.dart';
import 'statements_expense_section.dart';
import 'statements_insights_section.dart';
import 'money_flow_section.dart';
import 'statements_flow_section.dart';
import 'statements_sort_section.dart';
import 'statements_advances_section.dart';
import 'statements_daily_section.dart';
import 'statements_documents_section.dart';
import 'statements_holdings_section.dart';
import 'statements_fees_section.dart';
import 'statements_loans_section.dart';
import 'lock_gate.dart';
import 'statements_check_section.dart';
import 'statements_year_balance_section.dart';
import 'statements_month_section.dart';
import 'statements_transfers_section.dart';
import 'statements_strip_section.dart';
import 'statements_trend_sections.dart';
import 'statements_rent_section.dart';
import 'statements_sections.dart';
import 'paper_batch_import.dart';
import 'theme.dart';
import 'expandable_text.dart';
import 'plain_expansion.dart';

/// Analyse de relevés de compte (export CSV ou PDF) : dépenses par famille, budgets, paiements
/// qui reviennent, doublons, tendances. Rien n'est enregistré sauf les choix de famille et les
/// budgets (dans les réglages) ; rien ne part du téléphone.
class StatementsScreen extends StatefulWidget {
  const StatementsScreen({
    super.key,
    required this.items,
    this.settings,
    this.pickFile = pickBytesFile,
    this.pickFiles = pickBytesFiles,
    this.pdfReader = readPdfText,
    this.ocrReader = ocrPdfPages,
    this.sharer = const SystemFileSharer(),
    this.clipboard = const SystemClipboard(),
    this.sealIterations = defaultIterations,
    this.initialBytes,
    this.papers,
    this.collapseDetail = false,
    this.pcBridge,
    this.pcLink = const HttpPcLink(),
  });

  final ItemsController items;

  /// Réglage du pont PC : s'il est là, un bouton récupère les relevés posés sur l'ordinateur.
  final PcBridgeStore? pcBridge;

  /// Échange avec le PC ; remplacé par une fausse dans les tests.
  final PcLink pcLink;

  /// Replie le détail de l'analyse derrière les indicateurs (l'accueil de l'onglet Analyses).
  final bool collapseDetail;

  /// Réglages où se rangent les choix de famille et les budgets ; sans eux, l'écran les ignore.
  final SettingsController? settings;

  /// Choix du fichier ; remplacé par un faux dans les tests.
  final BytesFilePicker pickFile;

  /// Choix de plusieurs fichiers d'un coup ; remplacé par un faux dans les tests.
  final BytesFilesPicker pickFiles;

  /// Extraction du texte d'un PDF ; remplacée par un faux dans les tests.
  final PdfTextReader pdfReader;

  /// Lecture d'un PDF sans texte (un scan) par reconnaissance de texte ; remplacée par un faux dans
  /// les tests.
  final PdfOcrReader ocrReader;

  /// Envoi du dossier chiffré ; remplacé par un faux dans les tests.
  final FileSharer sharer;

  /// Presse-papiers du récapitulatif trimestriel ; remplacé par un faux dans les tests.
  final TextClipboard clipboard;

  /// Tours de la dérivation de clé ; réduits dans les tests.
  final int sealIterations;

  /// Relevé à analyser dès l'ouverture (un relevé rangé dans un dossier de papiers).
  final Uint8List? initialBytes;

  /// Papiers : les relevés déjà rangés dans les dossiers se lisent à l'ouverture, pour que l'écran
  /// montre l'analyse sans qu'on choisisse un fichier.
  final PapersController? papers;

  @override
  State<StatementsScreen> createState() => _StatementsScreenState();
}

class _StatementsScreenState extends State<StatementsScreen> {
  final _sources = <List<StatementLine>>[];
  final _sourceAccounts = <String>[];
  var _unlocked = false;
  var _skipped = 0;
  var _checked = 0;
  var _failed = 0;
  String? _message;

  /// Fichiers qui attendent sur le PC, connus après un appui sur le bouton de vérification.
  int? _pcWaiting;

  /// Dernière récupération réussie sur le PC, pour le rond d'état.
  DateTime? _lastFetch;
  var _scanned = false;
  final _added = <String>{};
  var _loadingStored = false;
  var _storedCount = 0;

  bool _isPdf(Uint8List pBytes) =>
      pBytes.length > 4 &&
      pBytes[0] == 0x25 &&
      pBytes[1] == 0x50 &&
      pBytes[2] == 0x44 &&
      pBytes[3] == 0x46;

  @override
  void initState() {
    super.initState();
    fireAndLog('dernière récupération', _loadLastFetch());
    if (widget.initialBytes case final vBytes?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _load(AppLocalizations.of(context), vBytes, pAppend: false);
        }
      });
    } else if (widget.papers != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          fireAndLog('relevés rangés', _loadStored());
        }
      });
    }
  }

  /// Relevés les plus récents des dossiers de papiers : au plus [_storedMax], les scans ne sont pas
  /// relus par reconnaissance de texte (trop long à l'ouverture).
  static const _storedMax = 24;

  /// Garde pour l'accueil les plafonds atteints le dernier mois lu des relevés rangés.
  void _publishBudgetAlerts() {
    final vSettings = widget.settings;
    final vLines = splitTransfers(
      mergeStatements(_sources),
      pOverrides: vSettings?.statementRules ?? const {},
    ).kept;
    if (vSettings == null || vLines.isEmpty) {
      return;
    }
    final vMonth = monthOf(
      vLines.map((pLine) => pLine.date).reduce((pA, pB) => pA.isAfter(pB) ? pA : pB),
    );
    fireAndLog(
      'alertes de budget',
      vSettings.setBudgetAlerts(
        budgetAlertsOf(
          budgetStatuses(
            vLines,
            vSettings.statementBudgets,
            vMonth,
            pOverrides: vSettings.statementRules,
          ),
          vMonth,
        ),
      ),
    );
  }

  /// « Société Générale · Compte courant 00012345678 » : la banque et le compte du relevé rangé.
  String _accountLabel(Paper pPaper) {
    final vBank = StatementBank.fromId(pPaper.bank);

    return [
      if (vBank != null && vBank != StatementBank.unknown) vBank.label,
      if (pPaper.account != null) pPaper.account!,
    ].join(' · ');
  }

  Future<void> _loadStored() async {
    final vPapers = widget.papers;
    final vStore = vPapers?.proofs;
    if (vPapers == null || vStore == null) {
      return;
    }
    final vTexts = AppLocalizations.of(context);
    final vStatements = <Paper>[
      for (final vFolder in vPapers.folders)
        for (final vPaper in vPapers.papersFor(vFolder.id))
          if (vPaper.kind == PaperKind.bankStatement && vPaper.proof != null) vPaper,
    ]..sort((pA, pB) => pB.period.compareTo(pA.period));
    setState(() => _loadingStored = true);
    var vRead = 0;
    for (final vPaper in vStatements.take(_storedMax)) {
      final vBytes = await vStore.read(vPaper.proof!);
      if (!mounted) {
        return;
      }
      if (vBytes == null) {
        continue;
      }
      final vBefore = _sources.length;
      await _load(vTexts, vBytes, pAppend: true, pAllowOcr: false, pAccount: _accountLabel(vPaper));
      if (_sources.length > vBefore) {
        vRead++;
      }
    }
    if (mounted) {
      _publishBudgetAlerts();
      setState(() {
        _loadingStored = false;
        _storedCount = vRead;
        if (_sources.isNotEmpty) {
          _message = null;
        }
      });
    }
  }

  /// Un seul geste pour un ou plusieurs relevés : chacun est lu et réuni aux précédents, sans
  /// doublons ; le premier remplace l'analyse seulement quand il n'y en a pas encore.
  Future<void> _chooseAny(AppLocalizations pTexts) async {
    final vFiles = await widget.pickFiles();
    final vHadLines = mergeStatements(_sources).isNotEmpty;
    final vNotStatements = <Uint8List>[];
    for (var vAt = 0; vAt < vFiles.length; vAt++) {
      final vLoaded = await _load(pTexts, vFiles[vAt], pAppend: vAt > 0 || vHadLines);
      if (!vLoaded) {
        vNotStatements.add(vFiles[vAt]);
      }
    }
    await _filePapers(vNotStatements);
  }

  /// Un fichier qui n'est pas un relevé (facture, bulletin, photo d'un papier) n'est pas perdu : il
  /// part au classement des papiers, qui lit sa sorte, son mois et son dossier.
  Future<void> _filePapers(List<Uint8List> pFiles) async {
    final vPapers = widget.papers;
    if (vPapers == null || pFiles.isEmpty || !mounted) {
      return;
    }
    final vFiled = await importPaperBatch(
      context,
      vPapers,
      settings: widget.settings,
      items: widget.items,
      pickedBytes: pFiles,
    );
    if (vFiled && mounted) {
      setState(() => _message = null);
    }
  }

  Future<void> _loadLastFetch() async {
    final vStore = widget.pcBridge;
    if (vStore == null) {
      return;
    }
    final vBridge = await vStore.load();
    if (mounted) {
      setState(() => _lastFetch = vBridge.lastFetch);
    }
  }

  /// Demande au PC combien de fichiers l'attendent ; un geste, jamais en tâche de fond.
  Future<void> _checkPc(AppLocalizations pTexts) async {
    final vStore = widget.pcBridge;
    if (vStore == null) {
      return;
    }
    final vBridge = await readyPcBridge(context, vStore);
    if (vBridge == null || !mounted) {
      return;
    }
    try {
      final vBox = await widget.pcLink.listBox(vBridge);
      if (mounted) {
        setState(() {
          _pcWaiting = vBox.length;
          _message = null;
        });
      }
    } on PcLinkException catch (pError) {
      if (mounted) {
        setState(() => _message = pTexts.pcBoxFailed(pError.reason));
      }
    }
  }

  /// Récupère sur le PC (dossier `a-envoyer`) les relevés que l'on y a posés, et les lit comme
  /// ceux que l'on choisit sur le téléphone.
  Future<void> _fromPc(AppLocalizations pTexts) async {
    final vStore = widget.pcBridge;
    if (vStore == null) {
      return;
    }
    final vResult = await pickFromPc(context, vStore, widget.pcLink, now: () => widget.items.now);
    if (!mounted) {
      return;
    }
    await _loadLastFetch();
    if (!mounted) {
      return;
    }
    if (vResult.message != null) {
      setState(() => _message = vResult.message);

      return;
    }
    final vHadLines = mergeStatements(_sources).isNotEmpty;
    final vFiled = <int>{};
    for (var vAt = 0; vAt < vResult.files.length; vAt++) {
      final vBefore = _sources.length;
      await _load(pTexts, vResult.files[vAt], pAppend: vAt > 0 || vHadLines);
      if (_sources.length > vBefore) {
        vFiled.add(vAt);
      }
    }
    // Un relevé lu passe dans l'historique du PC ; un relevé illisible reste dans la boîte
    await archiveOnPc(vStore, widget.pcLink, vResult, vFiled);
  }

  /// Lit un relevé (PDF, CSV ou dossier chiffré) et l'ajoute à l'analyse.
  Future<bool> _load(
    AppLocalizations pTexts,
    Uint8List pBytes, {
    required bool pAppend,
    bool pAllowOcr = true,
    String pAccount = '',
  }) async {
    final vSpan = startSpan('releves', 'lecture d\'un relevé de ${pBytes.length} octets');
    final vBytes = pBytes;
    final String vText;
    var vScanned = false;
    if (_isPdf(vBytes)) {
      try {
        var vRead = widget.pdfReader(vBytes);
        if (vRead.trim().isEmpty && pAllowOcr) {
          // Un scan : pas de texte dans le PDF, on le lit page par page
          vRead = await widget.ocrReader(vBytes) ?? '';
          vScanned = vRead.isNotEmpty;
        }
        vText = vRead;
      } on Object catch (pError) {
        final vFailure = classifyPdfError(pError);
        vSpan.end(
          'lecture du PDF impossible : ${pError.runtimeType} (${vFailure.name})',
          pLevel: LogLevel.error,
        );
        setState(
          () => _message = switch (vFailure) {
            PdfFailure.protectedByPassword => pTexts.statementsPdfProtected,
            PdfFailure.unknownStructure => pTexts.statementsPdfStructure,
            PdfFailure.unreadable => pTexts.statementsPdfFailed,
          },
        );

        return false;
      }
    } else {
      vText = utf8.decode(vBytes, allowMalformed: true);
    }
    if (isSealed(vText)) {
      await _openSealed(pTexts, vText, pAppend: pAppend);

      return true;
    }
    final vLayout = isLayoutStatement(vText);
    var vImport = vLayout ? parseLayoutStatement(vText) : parseStatementCsv(vText);
    var vCheck = vLayout ? checkLayoutBalances(vText) : null;
    var vKind = vLayout ? 'en mise en page' : 'CSV';
    var vFixed = 0;
    var vUnread = const <String>[];
    var vBank = '';
    if (vLayout || _isPdf(vBytes)) {
      // Banque reconnue, puis la lecture dont les soldes tombent le mieux
      final vRead = readPdfStatement(vText);
      vBank = ', banque ${vRead.bank.id}';
      if (vRead.statement.lines.isNotEmpty || vLayout) {
        vImport = vRead.statement;
        vCheck = BalanceCheck(checked: vRead.checked, failed: vRead.failed, unknown: 0);
        vKind = vRead.reader.label;
        vFixed = vRead.corrected;
        vUnread = vRead.unread;
      }
    }
    vSpan.end(
      'relevé $vKind$vBank : ${vImport.lines.length} opérations lues, '
      '${vImport.skipped} écartées'
      '${vCheck == null ? '' : ', soldes ${vCheck.checked} contrôlés / ${vCheck.failed} faux'}'
      '${vFixed > 0 ? ', sens corrigé pour $vFixed' : ''}',
      pLevel: vImport.lines.isEmpty || (vCheck?.failed ?? 0) > 0 ? LogLevel.warning : LogLevel.info,
    );
    for (final vShape in vUnread) {
      noteDetail('releves', 'ligne à date non lue : $vShape');
    }
    // Sans opération lue, la forme des lignes (jamais leur contenu) dit ce que le lecteur ne reconnaît pas
    for (final vShape
        in vImport.lines.isEmpty || ActivityLog.detailed
            ? [...statementShape(vText), ...statementHeadShapes(vText)]
            : const <String>[]) {
      if (vImport.lines.isEmpty) {
        noteActivity('releves', 'forme : $vShape', pLevel: LogLevel.warning);
      } else {
        noteDetail('releves', 'forme : $vShape');
      }
    }
    final vRead = vImport.lines.isNotEmpty;
    setState(() {
      if (!pAppend) {
        _sources.clear();
        _sourceAccounts.clear();
        _skipped = 0;
        _checked = 0;
        _failed = 0;
        _added.clear();
        _scanned = false;
      }
      if (vImport.lines.isEmpty) {
        _message = pTexts.statementsEmpty;

        return;
      }
      _message = null;
      _scanned = vScanned;
      _sources.add(vImport.lines);
      _sourceAccounts.add(pAccount);
      _skipped += vImport.skipped;
      _checked += vCheck?.checked ?? 0;
      _failed += vCheck?.failed ?? 0;
    });

    return vRead;
  }

  Future<String?> _askPassphrase(AppLocalizations pTexts, {required bool pCreating}) async {
    final vField = TextEditingController();
    final vText = await showDialog<String>(
      context: context,
      builder: (pDialog) => AlertDialog(
        title: Text(pTexts.backupPassphrase),
        content: TextField(
          key: const Key('pack-pass'),
          controller: vField,
          obscureText: true,
          decoration: InputDecoration(helperText: pCreating ? pTexts.backupPassphraseHint : null),
        ),
        actions: [
          TextButton(
            key: const Key('pack-ok'),
            onPressed: () => Navigator.of(pDialog).pop(vField.text),
            child: Text(pTexts.statementsBudgetSave),
          ),
        ],
      ),
    );
    if (vText == null) {
      return null;
    }
    if (pCreating && vText.length < 8) {
      setState(() => _message = pTexts.backupPassphraseShort);

      return null;
    }

    return vText;
  }

  Future<void> _openSealed(AppLocalizations pTexts, String pSealed, {required bool pAppend}) async {
    final vPassphrase = await _askPassphrase(pTexts, pCreating: false);
    if (vPassphrase == null) {
      return;
    }
    final vClear = await openText(pSealed, vPassphrase);
    final vLines = vClear == null ? null : unpackStatement(vClear);
    if (!mounted) {
      return;
    }
    setState(() {
      if (vLines == null || vLines.isEmpty) {
        _message = vLines == null ? pTexts.backupWrongPassphrase : pTexts.statementsEmpty;

        return;
      }
      if (!pAppend) {
        _sources.clear();
        _sourceAccounts.clear();
        _skipped = 0;
        _checked = 0;
        _failed = 0;
        _added.clear();
      }
      _message = null;
      _sources.add(vLines);
      _sourceAccounts.add('');
    });
  }

  Future<void> _export(AppLocalizations pTexts) async {
    final vPassphrase = await _askPassphrase(pTexts, pCreating: true);
    if (vPassphrase == null) {
      return;
    }
    final vSealed = await sealText(
      packStatement(mergeStatements(_sources)),
      vPassphrase,
      pIterations: widget.sealIterations,
    );
    await widget.sharer.shareText('jalon-releves-chiffre.json', vSealed, pMime: 'application/json');
    if (mounted) {
      setState(() => _message = pTexts.statementsExported);
    }
  }

  Future<void> _exportCsv() => widget.sharer.shareText(
    'jalon-releves.csv',
    exportStatementCsv(mergeStatements(_sources)),
    pMime: 'text/csv',
  );

  Future<void> _add(DetectedSubscription pFound) async {
    await widget.items.save(itemFromDetected(pFound, widget.items.newId()));
    setState(() => _added.add(pFound.id));
  }

  /// Entrées, sorties, solde et dépense moyenne d'un mois sur la période lue, en tuiles.
  Widget _figures(BuildContext pContext, AppLocalizations pTexts, StatementFigures pFigures) {
    final vColors = JalonColors.of(pContext);
    final vLocale = Localizations.localeOf(pContext);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);
    final vDate = DateFormat.yMMMd(vLocale.toString());
    final vPeriod = pTexts.tilePeriod(vDate.format(pFigures.first), vDate.format(pFigures.last));

    return KeyTileGrid(
      tiles: [
        KeyTile(
          icon: Icons.south_west,
          label: pTexts.tileIncome,
          value: money(pFigures.income),
          detail: vPeriod,
          color: vColors.upkeep,
          valueKey: const Key('tile-income'),
        ),
        KeyTile(
          icon: Icons.north_east,
          label: pTexts.tileSpending,
          value: money(pFigures.spending),
          detail: vPeriod,
          valueKey: const Key('tile-spending'),
        ),
        KeyTile(
          icon: Icons.account_balance_wallet_outlined,
          label: pTexts.tileBalance,
          value: money(pFigures.balance),
          color: pFigures.balance < 0 ? Theme.of(pContext).colorScheme.error : vColors.warranty,
          valueKey: const Key('tile-statement-balance'),
        ),
        KeyTile(
          icon: Icons.calendar_month_outlined,
          label: pTexts.tilePerMonth,
          value: money(pFigures.spendingPerMonth),
          color: vColors.muted,
          valueKey: const Key('tile-per-month'),
        ),
      ],
    );
  }

  /// Opérations lues, regroupées par compte (relevés rangés) ; les fichiers choisis à la main vont
  /// sous le nom vide.
  Map<String, List<StatementLine>> _linesByAccount() {
    final vByAccount = <String, List<List<StatementLine>>>{};
    for (var vAt = 0; vAt < _sources.length; vAt++) {
      vByAccount.putIfAbsent(_sourceAccounts[vAt], () => []).add(_sources[vAt]);
    }

    return {for (final vEntry in vByAccount.entries) vEntry.key: mergeStatements(vEntry.value)};
  }

  /// Tout le détail à plat (l'écran des relevés seul).
  List<Widget> _detail(
    BuildContext pContext,
    AppLocalizations vTexts,
    List<StatementLine> vLines,
    TransferSplit vSplit,
  ) => [for (final vGroup in _detailGroups(pContext, vTexts, vLines, vSplit)) ...vGroup];

  /// Le détail rangé en trois paquets, chacun replié derrière un titre court (l'onglet Argent).
  Widget _groupedDetail(
    BuildContext pContext,
    AppLocalizations vTexts,
    List<StatementLine> vLines,
    TransferSplit vSplit,
  ) {
    final vGroups = _detailGroups(pContext, vTexts, vLines, vSplit);
    final vTitles = [
      (Icons.donut_small_outlined, vTexts.statementsGroupSpending),
      (Icons.event_repeat_outlined, vTexts.statementsGroupPayments),
      (Icons.lightbulb_outline, vTexts.statementsGroupAdvice),
    ];

    return Column(
      children: [
        for (final (vAt, vGroup) in vGroups.indexed)
          if (vGroup.isNotEmpty)
            PlainExpansion(
              tileKey: Key('statements-group-$vAt'),
              icon: vTitles[vAt].$1,
              title: vTitles[vAt].$2,
              children: vGroup,
            ),
      ],
    );
  }

  List<List<Widget>> _detailGroups(
    BuildContext pContext,
    AppLocalizations vTexts,
    List<StatementLine> vLines,
    TransferSplit vSplit,
  ) => [
    [
      ...statementsCheckSection(pContext, vTexts, pLines: vLines),
      ...statementsDailySection(
        pContext,
        vTexts,
        pLines: vLines,
        pRules: widget.settings?.statementRules ?? const {},
        pNow: widget.items.now,
      ),
      ...statementsSortSection(
        pContext,
        vTexts,
        pCandidates: linesToSort(vLines, pOverrides: widget.settings?.statementRules ?? const {}),
        pSettings: widget.settings,
        pOnChanged: () => setState(() {}),
      ),
      ...statementsTransfersSection(pContext, vTexts, pSplit: vSplit),
      MoneyFlowSection(
        key: const Key('money-flow'),
        lines: vLines,
        overrides: widget.settings?.statementRules ?? const {},
      ),
      ...statementsStripSection(
        pContext,
        vTexts,
        pMonths: cashFlow(vLines, pOverrides: widget.settings?.statementRules ?? const {}),
      ),
      ...statementsFlowSection(
        pContext,
        vTexts,
        pMonths: cashFlow(vLines, pOverrides: widget.settings?.statementRules ?? const {}),
      ),
      ...statementsFamilyTrendSection(
        pContext,
        vTexts,
        pLines: vLines,
        pRules: widget.settings?.statementRules ?? const {},
      ),
      ...statementsYearBalanceSection(
        pContext,
        vTexts,
        pLines: vLines,
        pRules: widget.settings?.statementRules ?? const {},
      ),
      ...statementsMonthSection(
        pContext,
        vTexts,
        pLines: vLines,
        pRules: widget.settings?.statementRules ?? const {},
      ),
      ...statementsInsightsSection(
        pContext,
        vTexts,
        pLines: vLines,
        pRules: widget.settings?.statementRules ?? const {},
      ),
      ...[
        ...statementsAccountsSection(
          pContext,
          vTexts,
          pSummaries: accountSummaries(
            _linesByAccount(),
            pOverrides: widget.settings?.statementRules ?? const {},
          ),
        ),
        ...statementsYearSection(
          pContext,
          vTexts,
          pForecast: yearForecast(
            vLines,
            widget.items.now,
            pOverrides: widget.settings?.statementRules ?? const {},
          ),
        ),
        ...statementsForecastSection(
          pContext,
          vTexts,
          pForecast: monthForecast(
            vLines,
            widget.items.now,
            pOverrides: widget.settings?.statementRules ?? const {},
          ),
        ),
        statementsOverdraftSection(
          pSettings: widget.settings,
          pMonthOpen:
              monthForecast(
                vLines,
                widget.items.now,
                pOverrides: widget.settings?.statementRules ?? const {},
              ) !=
              null,
          pUpcoming: paymentsUntil(
            detectSubscriptions(vLines, pOverrides: widget.settings?.statementRules ?? const {}),
            DateTime(widget.items.now.year, widget.items.now.month, widget.items.now.day),
            overdraftHorizon(widget.items.now),
          ),
          pIncomes: incomesUntil(
            detectIncomes(vLines, pOverrides: widget.settings?.statementRules ?? const {}),
            vLines,
            DateTime(widget.items.now.year, widget.items.now.month, widget.items.now.day),
            overdraftHorizon(widget.items.now),
          ),
          pNow: widget.items.now,
        ),
      ],
    ],
    [
      ...statementsYearlySection(
        pContext,
        vTexts,
        pFound: detectSubscriptions(
          vLines,
          pOverrides: widget.settings?.statementRules ?? const {},
        ),
      ),
      statementsDocumentsSection(
        pContext,
        pLines: vLines,
        pRules: widget.settings?.statementRules ?? const {},
        pSharer: widget.sharer,
      ),
      if (widget.settings != null)
        StatementsAdvancesSection(settings: widget.settings!, now: widget.items.now),
      StatementsFeesSection(lines: vLines, rules: widget.settings?.statementRules ?? const {}),
      if (widget.settings != null)
        StatementsLoansSection(settings: widget.settings!, now: widget.items.now, lines: vLines),
      if (widget.settings != null)
        StatementsHoldingsSection(
          settings: widget.settings!,
          now: widget.items.now,
          sharer: widget.sharer,
        ),
      if (widget.settings != null)
        ListenableBuilder(
          listenable: widget.settings!,
          builder: (pBuilder, _) => Column(
            children: [
              StatementsRentSection(lines: vLines, settings: widget.settings!),
              StatementsExpenseSection(lines: vLines, settings: widget.settings!),
            ],
          ),
        ),
      ...StatementsSections(
        lines: vLines,
        skipped: _skipped,
        checked: _checked,
        failed: _failed,
        items: widget.items,
        settings: widget.settings,
        added: _added,
        onAdd: _add,
        onChanged: () => setState(() {}),
      ).build(pContext, vTexts),
    ],
    [
      ...statementsAdviceSections(
        pContext,
        vTexts,
        pLines: vLines,
        pRules: widget.settings?.statementRules ?? const {},
        pNow: widget.items.now,
        pSettings: widget.settings,
        pOnChanged: () => setState(() {}),
      ),
      ...statementsMoneySections(
        pContext,
        vTexts,
        pLines: vLines,
        pRules: widget.settings?.statementRules ?? const {},
        pNow: widget.items.now,
        pSettings: widget.settings,
        pClipboard: widget.clipboard,
      ),
    ],
  ];

  @override
  Widget build(BuildContext pContext) {
    final vLockSettings = widget.settings;
    if (vLockSettings != null && vLockSettings.lockStatements && !_unlocked) {
      return LockScreen(
        settings: vLockSettings,
        onUnlocked: () => setState(() => _unlocked = true),
      );
    }
    final vTexts = AppLocalizations.of(pContext);
    final vSplit = splitTransfers(
      mergeStatements(_sources),
      pOverrides: widget.settings?.statementRules ?? const {},
    );
    final vLines = vSplit.kept;

    return Scaffold(
      appBar: AppBar(
        title: Text(vTexts.statementsTitle),
        actions: [
          if (vLines.isNotEmpty)
            PopupMenuButton<String>(
              key: const Key('statements-more'),
              tooltip: vTexts.statementsExport,
              icon: const Icon(Icons.ios_share),
              onSelected: (pAction) => pAction == 'csv' ? _exportCsv() : _export(vTexts),
              itemBuilder: (_) => [
                PopupMenuItem(
                  key: const Key('statements-export'),
                  value: 'sealed',
                  child: ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: Text(vTexts.statementsExport),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  key: const Key('statements-export-csv'),
                  value: 'csv',
                  child: ListTile(
                    leading: const Icon(Icons.table_chart_outlined),
                    title: Text(vTexts.statementsExportCsv),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.papers != null)
              Padding(
                key: const Key('statements-stored'),
                padding: const EdgeInsets.only(bottom: 12),
                child: _loadingStored
                    ? const LinearProgressIndicator()
                    : Text(
                        _storedCount == 0
                            ? vTexts.statementsStoredNone
                            : vTexts.statementsStoredCount(_storedCount),
                      ),
              ),
            if (!(widget.collapseDetail && vLines.isNotEmpty)) ...[
              ExpandableText(vTexts.statementsIntro),
              const SizedBox(height: 12),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ActionTile(
                    tileKey: const Key('statements-pick'),
                    icon: Icons.upload_file_outlined,
                    label: vTexts.statementsChoose,
                    filled: true,
                    onTap: () => _chooseAny(vTexts),
                  ),
                ),
                if (widget.pcBridge != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionTile(
                      tileKey: const Key('statements-from-pc'),
                      icon: Icons.computer_outlined,
                      label: vTexts.statementsFromPc,
                      badge: _pcWaiting != null && _pcWaiting! > 0 ? '${_pcWaiting!}' : null,
                      light: fetchLevelOf(_lastFetch, widget.items.now),
                      onTap: () => _fromPc(vTexts),
                      onCheck: () => _checkPc(vTexts),
                      checkTooltip: vTexts.pcBoxCheck,
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                Expanded(
                  child: _ActionTile(
                    tileKey: const Key('letters-open'),
                    icon: Icons.mail_outline,
                    label: vTexts.lettersOpen,
                    onTap: () => Navigator.of(pContext).push(
                      MaterialPageRoute<void>(
                        builder: (_) => LettersScreen(today: widget.items.now),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (_message != null)
              Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!)),
            if (_scanned)
              Padding(
                key: const Key('statements-scanned'),
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _checked == 0
                      ? AppLocalizations.of(context).statementsScannedUnchecked
                      : AppLocalizations.of(context).statementsScanned,
                ),
              ),
            if (vLines.isNotEmpty && widget.collapseDetail)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: StatementsIndicatorsRow(
                  indicators: statementIndicators(
                    statementFigures(vLines),
                    buildStatementInsights(
                      vLines,
                      pOverrides: widget.settings?.statementRules ?? const {},
                    ),
                  ),
                ),
              ),
            if (vLines.isNotEmpty && widget.collapseDetail)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: CategoryDonut(
                  lines: vLines,
                  rules: widget.settings?.statementRules ?? const {},
                ),
              ),
            if (statementFigures(vLines) case final vFigures?)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _figures(pContext, vTexts, vFigures),
              ),
            if (vLines.isNotEmpty && widget.collapseDetail)
              PlainExpansion(
                tileKey: const Key('statements-detail'),
                icon: Icons.view_list_outlined,
                title: vTexts.statementsDetail,
                children: [_groupedDetail(pContext, vTexts, vLines, vSplit)],
              )
            else if (vLines.isNotEmpty)
              ..._detail(pContext, vTexts, vLines, vSplit),
          ],
        ),
      ),
    );
  }
}

/// Une des actions du haut de l'écran Relevés : une tuile avec son icône au-dessus du mot, toutes de
/// la même taille. Celle du PC porte en plus la pastille des fichiers en attente, le feu de la
/// dernière récupération et le bouton de vérification.
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.tileKey,
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
    this.badge,
    this.light,
    this.onCheck,
    this.checkTooltip,
  });

  final Key tileKey;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;
  final String? badge;
  final SendLevel? light;
  final VoidCallback? onCheck;
  final String? checkTooltip;

  @override
  Widget build(BuildContext pContext) {
    final vScheme = Theme.of(pContext).colorScheme;
    final vForeground = filled ? vScheme.onPrimary : vScheme.onSurface;

    return Stack(
      children: [
        Material(
          color: filled ? vScheme.primary : vScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: tileKey,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 88),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Badge(
                      key: badge == null ? null : const Key('statements-pc-waiting'),
                      isLabelVisible: badge != null,
                      label: Text(badge ?? ''),
                      child: Icon(icon, size: 28, color: vForeground),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(pContext).textTheme.labelLarge?.copyWith(color: vForeground),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (light case final SendLevel vLevel)
          Positioned(
            left: 8,
            top: 8,
            child: Container(
              key: Key('pc-fetch-light-${vLevel.name}'),
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: switch (vLevel) {
                  SendLevel.fresh => Colors.green,
                  SendLevel.late => Colors.orange,
                  SendLevel.silent => Colors.red,
                },
                shape: BoxShape.circle,
              ),
            ),
          ),
        if (onCheck != null)
          Positioned(
            right: 0,
            top: 0,
            child: IconButton(
              key: const Key('statements-pc-check'),
              tooltip: checkTooltip,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.sync, size: 20),
              onPressed: onCheck,
            ),
          ),
      ],
    );
  }
}

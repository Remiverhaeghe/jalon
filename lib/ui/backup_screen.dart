import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/profile_sheet.dart';
import '../logic/profiles.dart';
import '../state/holding_costs_store.dart';
import '../state/holdings_store.dart';
import '../state/loans_store.dart';
import '../logic/agenda.dart';
import '../logic/backup.dart';
import '../logic/backup_proofs.dart';
import '../logic/csv.dart';
import '../logic/crash_log.dart';
import '../logic/exchange.dart';
import '../logic/ics.dart';
import '../logic/ics_import.dart';
import '../logic/item.dart';
import '../logic/meters_exchange.dart';
import '../logic/money.dart';
import '../logic/pc_bridge.dart';
import '../logic/recap.dart';
import '../logic/recovery_crypto.dart';
import '../logic/secret_box.dart';
import '../net/pc_link.dart';
import '../net/sync_link.dart';
import '../net/sync_link_default.dart';
import '../state/backup_data.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/sync_runner.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import '../storage/paper_store.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/text_clipboard.dart';
import '../storage/weekly_send_store.dart';
import 'emergency_sheet_share.dart';
import 'profile_sheet_share.dart';
import 'month_summary_share.dart';
import 'year_review_share.dart';
import 'pc_box_picker.dart';
import 'pc_bridge_dialog.dart';
import 'weekly_send_section.dart';
import '../logic/activity_log.dart';
import '../logic/diagnostic_files.dart';
import '../logic/app_version.dart';
import 'activity_screen.dart';
import 'diagnostics.dart';
import '../logic/self_test.dart';
import 'expandable_text.dart';

/// Sauvegarde et restauration par le presse-papiers : aucun réseau, aucune autorisation. On colle
/// la sauvegarde dans une note, et on la recopie pour restaurer.
class BackupScreen extends StatefulWidget {
  const BackupScreen({
    super.key,
    required this.items,
    this.clipboard = const SystemClipboard(),
    this.sharer = const SystemFileSharer(),
    this.pickFile = pickTextFile,
    this.papers,
    this.settings,
    this.crashLog,
    this.pcBridge,
    this.weeklySend,
    this.pcLink = const HttpPcLink(),
    this.syncLink,
    this.sealIterations = defaultIterations,
  });

  final ItemsController items;

  /// Papiers, sauvegardés et restaurés avec les éléments dans la sauvegarde chiffrée.
  final PapersController? papers;

  /// Réglages saisis (proches, dossiers, coffre, budgets) : ils partent dans la sauvegarde chiffrée.
  final SettingsController? settings;

  /// Journal local des plantages ; sans lui, le bouton n'apparaît pas.
  final CrashLog? crashLog;

  /// Réglage du dépôt sur le PC de la maison ; sans lui (version web), les boutons n'apparaissent
  /// pas.
  final PcBridgeStore? pcBridge;

  /// Réglage de l'envoi hebdomadaire vers le PC ; sans lui, la section n'apparaît pas.
  final WeeklySendStore? weeklySend;
  final PcLink pcLink;
  final SyncLink? syncLink;

  /// Tours de la dérivation de clé ; réduits dans les tests pour qu'ils restent rapides.
  final int sealIterations;
  final TextClipboard clipboard;
  final FileSharer sharer;

  /// Choix d'un fichier de sauvegarde ; remplacé par un faux dans les tests.
  final TextFilePicker pickFile;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  String? _message;

  Future<void> _copy(AppLocalizations pTexts) async {
    final vItems = widget.items.allItems;
    await widget.clipboard.write(exportBackup(vItems, widget.items.now));
    setState(() => _message = pTexts.backupCopied(pTexts.itemsCount(vItems.length)));
  }

  Future<void> _copyCsv(AppLocalizations pTexts) async {
    final vItems = widget.items.allItems;
    await widget.clipboard.write(exportCsv(vItems));
    setState(() => _message = pTexts.csvCopied(pTexts.itemsCount(vItems.length)));
  }

  Future<void> _shareIcs(AppLocalizations pTexts) {
    final vEvents = widget.items.allEvents;
    final vContent = exportIcs(
      vEvents,
      widget.items.now,
      (pEvent) => pTexts.icsSummary(pEvent.item.name, _icsWhat(pTexts, pEvent.kind)),
    );

    return widget.sharer.shareText('jalon.ics', vContent, pMime: 'text/calendar');
  }

  /// Relit un agenda (.ics) : les événements qui reviennent tous les mois ou tous les ans
  /// deviennent des entretiens, après confirmation.
  Future<void> _importIcs(AppLocalizations pTexts) async {
    final vText = await widget.pickFile();
    if (vText == null || !mounted) {
      return;
    }
    var vNext = int.parse(widget.items.newId());
    final vPlan = planIcsImport(
      parseIcs(vText),
      widget.items.allItems,
      widget.items.now,
      () => '${vNext++}',
    );
    noteActivity('import', 'agenda : ${vPlan.items.length} à ajouter, ${vPlan.skipped} laissé(s)');
    if (vPlan.items.isEmpty) {
      setState(() => _message = pTexts.icsImportNothing(vPlan.skipped));

      return;
    }
    final vOk = await showDialog<bool>(
      context: context,
      builder: (pDialog) => AlertDialog(
        title: Text(pTexts.icsImportTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final vItem in vPlan.items)
                Text(pTexts.icsImportLine(vItem.name, vItem.everyMonths ?? 0)),
              if (vPlan.skipped > 0) ...[
                const SizedBox(height: 8),
                Text(pTexts.icsImportSkipped(vPlan.skipped)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(pDialog, false), child: Text(pTexts.cancel)),
          FilledButton(
            key: const Key('ics-import-confirm'),
            onPressed: () => Navigator.pop(pDialog, true),
            child: Text(pTexts.icsImportConfirm(vPlan.items.length)),
          ),
        ],
      ),
    );
    if (vOk != true) {
      return;
    }
    for (final vItem in vPlan.items) {
      await widget.items.save(vItem);
    }
    if (mounted) {
      setState(() => _message = pTexts.icsImportDone(vPlan.items.length));
    }
  }

  /// Pièces d'identité des dossiers du profil montré.
  List<SheetIdentity> _sheetIdentities() {
    final vPapers = widget.papers;
    if (vPapers == null) {
      return const [];
    }

    return [
      for (final vFolder in vPapers.foldersOfView(widget.items.view))
        for (final vDocument in vPapers.identitiesFor(vFolder.id))
          SheetIdentity(folder: vFolder.name, document: vDocument),
    ];
  }

  Future<void> _shareProfileSheet(AppLocalizations pTexts, SettingsController pSettings) async {
    final vOwner = widget.items.view.ownerId;
    final vName = pSettings.profiles
        .where((pProfile) => pProfile.id == vOwner)
        .map((pProfile) => pProfile.name)
        .firstOrNull;
    final vDone = await shareProfileSheet(
      context,
      pItems: widget.items.items,
      pName: vOwner == null ? pTexts.profileSheetAll : (vName ?? pTexts.profileSheetMe),
      pNow: widget.items.now,
      pSharer: widget.sharer,
      pIdentities: _sheetIdentities(),
      pHoldings: inView(pSettings.holdings, pSettings.profileView, (pOne) => pOne.ownerId),
      pLoans: inView(pSettings.loans, pSettings.profileView, (pOne) => pOne.ownerId),
      pCosts: pSettings.holdingCosts,
    );
    if (!vDone && mounted) {
      setState(() => _message = pTexts.profileSheetEmpty);
    }
  }

  Future<void> _shareEmergency(AppLocalizations pTexts, SettingsController pSettings) async {
    final vDone = await shareEmergencySheet(
      context,
      pItems: widget.items.allItems,
      pPeople: pSettings.people,
      pNow: widget.items.now,
      pSharer: widget.sharer,
    );
    if (!vDone && mounted) {
      setState(() => _message = pTexts.emergencyEmpty);
    }
  }

  Future<void> _shareYearReview(AppLocalizations pTexts) async {
    final vNow = widget.items.now;
    final vDone = await shareYearReview(
      context,
      pItems: widget.items.allItems,
      pYear: vNow.year,
      pNow: vNow,
      pSharer: widget.sharer,
    );
    if (!vDone && mounted) {
      setState(() => _message = pTexts.yearReviewEmpty);
    }
  }

  Future<void> _shareMonthSummary(AppLocalizations pTexts) async {
    final vDone = await shareMonthSummary(
      context,
      pEvents: widget.items.allEvents,
      pNow: widget.items.now,
      pSharer: widget.sharer,
    );
    if (!vDone && mounted) {
      setState(() => _message = pTexts.monthSummaryEmpty);
    }
  }

  Future<void> _shareRecap(AppLocalizations pTexts) {
    final vLanguage = Localizations.localeOf(context).languageCode;
    final vFormat = DateFormat.yMd(vLanguage);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vRecap = buildRecap(widget.items.allItems, widget.items.now);
    final vLines = [
      pTexts.recapTitle(vFormat.format(widget.items.now)),
      pTexts.recapSubscriptions(money(vRecap.monthlyCents), money(vRecap.yearlyCents)),
      if (vRecap.upkeepYearlyCents > 0) pTexts.totalUpkeepPerYear(money(vRecap.upkeepYearlyCents)),
      if (vRecap.savedYearlyCents > 0) pTexts.recapSaved(money(vRecap.savedYearlyCents)),
      for (final vGroup in vRecap.byGroup.entries)
        pTexts.recapGroup(vGroup.key, money(vGroup.value)),
      if (vRecap.next.isNotEmpty) pTexts.recapNext,
      for (final vEvent in vRecap.next)
        pTexts.recapRow(
          vFormat.format(vEvent.date),
          vEvent.item.name,
          _icsWhat(pTexts, vEvent.kind),
        ),
    ];

    return widget.sharer.shareText(
      'jalon-recapitulatif.txt',
      vLines.join('\n'),
      pMime: 'text/plain',
    );
  }

  String _icsWhat(AppLocalizations pTexts, DueKind pKind) => switch (pKind) {
    DueKind.renewal => pTexts.icsRenewal,
    DueKind.notice => pTexts.icsNotice,
    DueKind.maintenance => pTexts.icsMaintenance,
    DueKind.expiry => pTexts.icsExpiry,
    DueKind.endOfLife => pTexts.icsEndOfLife,
    DueKind.promoEnd => pTexts.icsPromoEnd,
    DueKind.mileage => pTexts.icsMileage,
  };

  Future<void> _shareBackup(AppLocalizations pTexts) async {
    final vItems = widget.items.allItems;
    await widget.sharer.shareText(
      'jalon-sauvegarde.json',
      exportBackup(vItems, widget.items.now),
      pMime: 'application/json',
    );
  }

  Future<void> _shareExchange() async {
    await widget.sharer.shareText(
      'jalon-echeances.json',
      exportExchange(widget.items.allItems, widget.items.now),
      pMime: 'application/json',
    );
  }

  /// Ajoute l'entretien et les garanties d'un fichier de Home ou d'Atelier, sans toucher à ce qui
  /// existe déjà.
  Future<void> _importExchange(AppLocalizations pTexts) async {
    final vText = await widget.pickFile();
    if (vText == null) {
      return;
    }
    final vRead = importExchange(vText);
    if (vRead == null) {
      noteActivity('import', 'fichier d\'échéances illisible');
      setState(() => _message = pTexts.exchangeInvalid);

      return;
    }
    final vNew = newFromExchange(widget.items.allItems, vRead);
    noteActivity('import', 'fichier d\'échéances : ${vNew.length} élément(s) ajouté(s)');
    for (final vItem in vNew) {
      await widget.items.save(vItem);
    }
    if (!mounted) {
      return;
    }
    setState(
      () => _message = vNew.isEmpty
          ? pTexts.exchangeNothingNew
          : pTexts.exchangeImported(pTexts.itemsCount(vNew.length)),
    );
  }

  /// Fusionne les éléments avec la version chiffrée gardée par le PC, puis la remplace.
  Future<void> _sync(AppLocalizations pTexts, PcBridgeStore pStore) async {
    final vPassphrase = await _askPassphrase(pTexts, pCreating: false);
    if (vPassphrase == null || vPassphrase.isEmpty || !mounted) {
      return;
    }
    final vOutcome = await runSync(
      pLink: widget.syncLink ?? openSyncLink(),
      pBridgeStore: pStore,
      pItems: widget.items,
      pSettings: widget.settings,
      pPapers: widget.papers,
      pPassphrase: vPassphrase,
      pIterations: widget.sealIterations,
    );
    if (!mounted) {
      return;
    }
    setState(
      () => _message = switch (vOutcome.status) {
        SyncStatus.done =>
          '${pTexts.syncDone(vOutcome.added, vOutcome.updated, vOutcome.removed)}'
              '${vOutcome.extras > 0 ? ' ${pTexts.syncExtras(vOutcome.extras)}' : ''}'
              '${vOutcome.photos > 0 ? ' ${pTexts.syncPhotos(vOutcome.photos)}' : ''}',
        SyncStatus.noBridge => pTexts.syncNoBridge,
        SyncStatus.wrongPassphrase => pTexts.syncWrongPassphrase,
        SyncStatus.failed => pTexts.syncFailed(vOutcome.reason ?? ''),
      },
    );
  }

  /// Demande le mot de passe d'une sauvegarde chiffrée ; null quand on renonce. À la création,
  /// [pCreating] impose 8 caractères au moins.
  Future<String?> _askPassphrase(AppLocalizations pTexts, {required bool pCreating}) async {
    final vController = TextEditingController();
    String? vError;

    return showDialog<String>(
      context: context,
      builder: (pDialog) => StatefulBuilder(
        builder: (pBuilder, pSet) => AlertDialog(
          title: Text(pTexts.backupPassphrase),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (pCreating) Text(pTexts.backupPassphraseHint),
              TextField(
                key: const Key('passphrase'),
                controller: vController,
                obscureText: true,
                autofocus: true,
                decoration: InputDecoration(labelText: pTexts.backupPassphrase),
              ),
              if (vError != null) Text(vError!),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(pDialog), child: Text(pTexts.cancel)),
            FilledButton(
              key: const Key('passphrase-ok'),
              onPressed: () {
                if (pCreating && vController.text.length < 8) {
                  pSet(() => vError = pTexts.backupPassphraseShort);

                  return;
                }
                Navigator.pop(pDialog, vController.text);
              },
              child: Text(pTexts.backupRestore),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _shareCrashLog(AppLocalizations pTexts, CrashLog pLog) async {
    if (pLog.isEmpty) {
      setState(() => _message = pTexts.crashNone);

      return;
    }
    await widget.sharer.shareText(
      'jalon-plantages.txt',
      withVersionHeader(pLog.text),
      pMime: 'text/plain',
    );
  }

  Future<void> _shareSealed(AppLocalizations pTexts) async {
    final vSealed = await _sealedBackup(pTexts);
    if (vSealed == null) {
      return;
    }
    await widget.sharer.shareText(
      'jalon-sauvegarde-chiffree.json',
      vSealed,
      pMime: 'application/json',
    );
    if (mounted) {
      setState(() => _message = pTexts.backupSealed);
    }
  }

  /// Dépose sur le PC la sauvegarde chiffrée (mot de passe demandé), le fichier d'échange des
  /// Faits sur les données (des nombres, jamais de contenu) pour le rapport de problème.
  List<String> _reportFacts() => reportFacts(widget.items, widget.papers, widget.settings);

  Map<String, String> _diagnosticFiles(DateTime pNow) => diagnosticTexts(
    pLog: ActivityLog.current,
    pNow: pNow,
    pFacts: _reportFacts(),
    pCrashLines: widget.crashLog?.lines ?? const [],
  );

  List<SelfCheck> _selfChecks() => selfChecks(widget.items, widget.papers);

  /// échéances et le journal des plantages, avec la date dans le nom. S'arrête au premier refus.
  Future<void> _sendToPc(AppLocalizations pTexts, PcBridgeStore pStore) async {
    final vBridge = await readyPcBridge(context, pStore);
    if (vBridge == null || !mounted) {
      return;
    }
    final vSealed = await _sealedBackup(pTexts);
    if (vSealed == null) {
      return;
    }
    final vNow = widget.items.now;
    final vFiles = <String, String>{
      bridgeFileName('sauvegarde-chiffree', 'json', vNow): vSealed,
      bridgeFileName('echeances', 'json', vNow): exportExchange(widget.items.allItems, vNow),
      if (widget.settings case final SettingsController vSettings)
        if (vSettings.meters.isNotEmpty)
          bridgeFileName('compteurs', 'json', vNow): exportMetersExchange(vSettings.meters, vNow),
      for (final vFile in _diagnosticFiles(vNow).entries)
        bridgeFileName(vFile.key, 'txt', vNow): vFile.value,
    };
    var vSent = 0;
    String? vError;
    for (final vFile in vFiles.entries) {
      try {
        await widget.pcLink.send(vBridge, vFile.key, utf8.encode(vFile.value));
        vSent++;
      } on PcLinkException catch (pError) {
        vError = pError.reason;
        break;
      }
    }
    noteActivity('pont', vError == null ? '$vSent fichier(s) déposé(s)' : 'envoi arrêté');
    if (mounted) {
      setState(() => _message = vError == null ? pTexts.pcSent(vSent) : pTexts.pcFailed(vError));
    }
  }

  Future<void> _editPc(PcBridgeStore pStore) async {
    final vCurrent = await pStore.load();
    if (!mounted) {
      return;
    }
    final vNew = await askPcBridge(context, vCurrent);
    if (vNew != null) {
      await pStore.save(vNew);
    }
  }

  /// Sauvegarde complète chiffrée par un mot de passe demandé ici ; null si on renonce.
  Future<String?> _sealedBackup(AppLocalizations pTexts) async {
    final vPassphrase = await _askPassphrase(pTexts, pCreating: true);
    if (vPassphrase == null) {
      return null;
    }
    final vClear = await buildBackupClear(
      pItems: widget.items,
      pPapers: widget.papers,
      pSettings: widget.settings,
    );
    final rSealed = await sealText(vClear, vPassphrase, pIterations: widget.sealIterations);

    return rSealed;
  }

  /// Ouvre une sauvegarde chiffrée : les éléments et, s'il y en a, les papiers et les pièces.
  Future<_Opened?> _openSealed(AppLocalizations pTexts, String pText) async {
    final vPassphrase = await _askPassphrase(pTexts, pCreating: false);
    if (vPassphrase == null) {
      return null;
    }
    return _parseClear(pTexts, await openText(pText, vPassphrase));
  }

  /// Ouvre une sauvegarde de l'envoi hebdomadaire, chiffrée pour la clé de récupération.
  Future<_Opened?> _openRecovery(AppLocalizations pTexts, String pText) async {
    final vKey = await askRecoveryKey(context);
    if (vKey == null) {
      return null;
    }

    return _parseClear(pTexts, await decryptWithRecovery(pText, vKey));
  }

  _Opened? _parseClear(AppLocalizations pTexts, String? pClear) {
    Object? vJson;
    try {
      vJson = pClear == null ? null : jsonDecode(pClear);
    } on FormatException {
      vJson = null;
    }
    final vItems = vJson is Map<String, Object?> && vJson['items'] is String
        ? importBackup(vJson['items']! as String)
        : null;
    if (vItems == null) {
      setState(() => _message = pTexts.backupWrongPassphrase);

      return null;
    }
    final vMap = vJson! as Map<String, Object?>;

    return _Opened(
      vItems,
      vMap['papers'] == null ? null : PaperData.fromJson(vMap['papers']),
      decodeProofs(vMap['proofs']),
      decodeProofs(vMap['paperProofs']),
      vMap['settings'],
    );
  }

  Future<void> _restore(
    AppLocalizations pTexts, {
    bool pFromFile = false,
    bool pFromPc = false,
  }) async {
    String? vText;
    PcBoxResult? vFetched;
    if (pFromPc) {
      final vStore = widget.pcBridge;
      if (vStore == null) {
        return;
      }
      final vResult = await pickFromPc(context, vStore, widget.pcLink);
      if (!mounted) {
        return;
      }
      if (vResult.message != null) {
        setState(() => _message = vResult.message);

        return;
      }
      if (vResult.files.isEmpty) {
        return;
      }
      vFetched = vResult;
      vText = utf8.decode(vResult.files.first, allowMalformed: true);
    } else {
      vText = pFromFile ? await widget.pickFile() : await widget.clipboard.read();
    }
    if (vText == null && pFromFile) {
      return;
    }
    PaperData? vPapers;
    Object? vSettingsData;
    List<JalonItem>? vItems;
    _Opened? vOpened;
    if (isSealed(vText ?? '') || isRecoveryEncrypted(vText ?? '')) {
      vOpened = isRecoveryEncrypted(vText!)
          ? await _openRecovery(pTexts, vText)
          : await _openSealed(pTexts, vText);
      vItems = vOpened?.items;
      vPapers = vOpened?.papers;
      vSettingsData = vOpened?.settings;
      if (vItems == null) {
        return;
      }
    } else {
      vItems = importBackup(vText ?? '');
    }
    if (vItems == null) {
      noteActivity('sauvegarde', 'restauration : fichier illisible');
      setState(() => _message = pTexts.backupInvalid);

      return;
    }
    if (!mounted) {
      return;
    }
    final List<JalonItem> vRestored = vItems;
    final vSure = await showDialog<bool>(
      context: context,
      builder: (pDialogContext) => AlertDialog(
        title: Text(pTexts.backupRestoreTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pTexts.backupRestoreBody(pTexts.itemsCount(vRestored.length))),
            const SizedBox(height: 12),
            Text(
              pTexts.backupRestorePreview(
                widget.items.items.length,
                vRestored.length,
                widget.papers?.data.papers.length ?? 0,
                vPapers?.papers.length ?? widget.papers?.data.papers.length ?? 0,
              ),
              key: const Key('restore-preview'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(pDialogContext).pop(false),
            child: Text(pTexts.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(pDialogContext).pop(true),
            child: Text(pTexts.backupRestore),
          ),
        ],
      ),
    );
    if (vSure ?? false) {
      await widget.items.replaceAll(vRestored);
      if (vPapers != null) {
        await widget.papers?.replaceAll(vPapers);
      }
      if (vSettingsData != null) {
        await widget.settings?.restoreBackupData(vSettingsData);
      }
      for (final vEntry in (vOpened?.proofs ?? const <String, Uint8List>{}).entries) {
        await widget.items.proofs?.put(vEntry.key, vEntry.value);
      }
      for (final vEntry in (vOpened?.paperProofs ?? const <String, Uint8List>{}).entries) {
        await widget.papers?.proofs?.put(vEntry.key, vEntry.value);
      }
      noteActivity('sauvegarde', 'restauration : ${vRestored.length} élément(s)');
      final vBridge = widget.pcBridge;
      if (vFetched != null && vBridge != null) {
        // La sauvegarde restaurée passe dans l'historique du PC
        await archiveOnPc(vBridge, widget.pcLink, vFetched, {0});
      }
      if (!mounted) {
        return;
      }
      setState(() => _message = pTexts.backupRestored(pTexts.itemsCount(vRestored.length)));
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.backupTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ExpandableText(vTexts.backupIntro),
            const SizedBox(height: 24),
            FilledButton(onPressed: () => _copy(vTexts), child: Text(vTexts.backupCopy)),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () => _restore(vTexts), child: Text(vTexts.backupRestore)),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => _shareBackup(vTexts),
              child: Text(vTexts.backupShareFile),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => _restore(vTexts, pFromFile: true),
              child: Text(vTexts.backupRestoreFile),
            ),
            if (widget.pcBridge != null) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('backup-restore-pc'),
                onPressed: () => _restore(vTexts, pFromPc: true),
                child: Text(vTexts.backupRestorePc),
              ),
            ],
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('backup-sealed'),
              onPressed: () => _shareSealed(vTexts),
              child: Text(vTexts.backupEncrypt),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: () => _copyCsv(vTexts), child: Text(vTexts.csvCopy)),
            TextButton(onPressed: () => _shareIcs(vTexts), child: Text(vTexts.icsButton)),
            TextButton(
              key: const Key('ics-import'),
              onPressed: () => _importIcs(vTexts),
              child: Text(vTexts.icsImport),
            ),
            TextButton(
              key: const Key('backup-recap'),
              onPressed: () => _shareRecap(vTexts),
              child: Text(vTexts.recapButton),
            ),
            TextButton(
              key: const Key('backup-month-summary'),
              onPressed: () => _shareMonthSummary(vTexts),
              child: Text(vTexts.monthSummaryButton),
            ),
            TextButton(
              key: const Key('backup-year-review'),
              onPressed: () => _shareYearReview(vTexts),
              child: Text(vTexts.yearReviewButton),
            ),
            if (widget.settings case final SettingsController vSettings)
              TextButton(
                key: const Key('backup-profile-sheet'),
                onPressed: () => _shareProfileSheet(vTexts, vSettings),
                child: Text(vTexts.profileSheetButton),
              ),
            if (widget.settings case final SettingsController vSettings)
              TextButton(
                key: const Key('backup-emergency'),
                onPressed: () => _shareEmergency(vTexts, vSettings),
                child: Text(vTexts.emergencyButton),
              ),
            TextButton(
              key: const Key('backup-exchange-share'),
              onPressed: _shareExchange,
              child: Text(vTexts.exchangeShare),
            ),
            TextButton(
              key: const Key('backup-exchange-import'),
              onPressed: () => _importExchange(vTexts),
              child: Text(vTexts.exchangeImport),
            ),
            if (widget.crashLog case final CrashLog vCrash)
              TextButton(
                key: const Key('backup-crash'),
                onPressed: () => _shareCrashLog(vTexts, vCrash),
                child: Text(vTexts.crashShare),
              ),
            TextButton.icon(
              key: const Key('backup-activity'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ActivityScreen(
                    log: ActivityLog.current,
                    sharer: widget.sharer,
                    settings: widget.settings,
                    facts: _reportFacts(),
                    crashLines: widget.crashLog?.lines ?? const [],
                    checks: _selfChecks(),
                    clock: () => widget.items.now,
                  ),
                ),
              ),
              icon: Badge(
                key: const Key('backup-activity-badge'),
                isLabelVisible: ActivityLog.current.recentProblems(widget.items.now) > 0,
                child: const Icon(Icons.receipt_long_outlined),
              ),
              label: Text(vTexts.activityOpen),
            ),
            if (widget.pcBridge case final PcBridgeStore vStore) ...[
              const SizedBox(height: 8),
              // Le navigateur ne dépose pas de fichiers sur le PC : seulement la synchronisation
              if (!kIsWeb)
                FilledButton.tonalIcon(
                  key: const Key('backup-pc'),
                  onPressed: () => _sendToPc(vTexts, vStore),
                  icon: const Icon(Icons.computer),
                  label: Text(vTexts.pcSend),
                ),
              FilledButton.tonalIcon(
                key: const Key('backup-sync'),
                onPressed: () => _sync(vTexts, vStore),
                icon: const Icon(Icons.sync),
                label: Text(vTexts.syncOpen),
              ),
              TextButton.icon(
                key: const Key('backup-pc-settings'),
                onPressed: () => _editPc(vStore),
                icon: const Icon(Icons.settings_ethernet),
                label: Text(vTexts.pcSettings),
              ),
            ],
            if (widget.weeklySend case final WeeklySendStore vWeekly)
              if (widget.pcBridge != null)
                WeeklySendSection(store: vWeekly, now: () => widget.items.now),
            if (_message != null) ...[
              const SizedBox(height: 16),
              Semantics(liveRegion: true, child: Text(_message!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Contenu d'une sauvegarde chiffrée ouverte.
class _Opened {
  const _Opened(this.items, this.papers, this.proofs, this.paperProofs, this.settings);

  final List<JalonItem> items;
  final PaperData? papers;
  final Map<String, Uint8List> proofs;
  final Map<String, Uint8List> paperProofs;
  final Object? settings;
}

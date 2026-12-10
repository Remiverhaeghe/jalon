import 'dart:convert';

import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/agenda.dart';
import '../logic/backup.dart';
import '../logic/csv.dart';
import '../logic/ics.dart';
import '../logic/item.dart';
import '../logic/secret_box.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../storage/file_sharer.dart';
import '../storage/paper_store.dart';
import '../storage/text_clipboard.dart';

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
    this.sealIterations = defaultIterations,
  });

  final ItemsController items;

  /// Papiers, sauvegardés et restaurés avec les éléments dans la sauvegarde chiffrée.
  final PapersController? papers;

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
    final vItems = widget.items.items;
    await widget.clipboard.write(exportBackup(vItems, widget.items.now));
    setState(() => _message = pTexts.backupCopied(pTexts.itemsCount(vItems.length)));
  }

  Future<void> _copyCsv(AppLocalizations pTexts) async {
    final vItems = widget.items.items;
    await widget.clipboard.write(exportCsv(vItems));
    setState(() => _message = pTexts.csvCopied(pTexts.itemsCount(vItems.length)));
  }

  Future<void> _shareIcs(AppLocalizations pTexts) {
    final vEvents = widget.items.events;
    final vContent = exportIcs(
      vEvents,
      widget.items.now,
      (pEvent) => pTexts.icsSummary(pEvent.item.name, _icsWhat(pTexts, pEvent.kind)),
    );

    return widget.sharer.shareText('jalon.ics', vContent, pMime: 'text/calendar');
  }

  String _icsWhat(AppLocalizations pTexts, DueKind pKind) => switch (pKind) {
    DueKind.renewal => pTexts.icsRenewal,
    DueKind.notice => pTexts.icsNotice,
    DueKind.maintenance => pTexts.icsMaintenance,
    DueKind.expiry => pTexts.icsExpiry,
    DueKind.mileage => pTexts.icsMileage,
  };

  Future<void> _shareBackup(AppLocalizations pTexts) async {
    final vItems = widget.items.items;
    await widget.sharer.shareText(
      'jalon-sauvegarde.json',
      exportBackup(vItems, widget.items.now),
      pMime: 'application/json',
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

  Future<void> _shareSealed(AppLocalizations pTexts) async {
    final vPassphrase = await _askPassphrase(pTexts, pCreating: true);
    if (vPassphrase == null) {
      return;
    }
    final vClear = jsonEncode({
      'items': exportBackup(widget.items.items, widget.items.now),
      if (widget.papers case final PapersController vPapers) 'papers': vPapers.data.toJson(),
    });
    final vSealed = await sealText(vClear, vPassphrase, pIterations: widget.sealIterations);
    await widget.sharer.shareText(
      'jalon-sauvegarde-chiffree.json',
      vSealed,
      pMime: 'application/json',
    );
    if (mounted) {
      setState(() => _message = pTexts.backupSealed);
    }
  }

  /// Ouvre une sauvegarde chiffrée : les éléments et, s'il y en a, les papiers.
  Future<(List<JalonItem>, PaperData?)?> _openSealed(AppLocalizations pTexts, String pText) async {
    final vPassphrase = await _askPassphrase(pTexts, pCreating: false);
    if (vPassphrase == null) {
      return null;
    }
    final vClear = await openText(pText, vPassphrase);
    Object? vJson;
    try {
      vJson = vClear == null ? null : jsonDecode(vClear);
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
    final vPapers = (vJson! as Map<String, Object?>)['papers'];

    return (vItems, vPapers == null ? null : PaperData.fromJson(vPapers));
  }

  Future<void> _restore(AppLocalizations pTexts, {bool pFromFile = false}) async {
    final vText = pFromFile ? await widget.pickFile() : await widget.clipboard.read();
    if (vText == null && pFromFile) {
      return;
    }
    PaperData? vPapers;
    List<JalonItem>? vItems;
    if (isSealed(vText ?? '')) {
      final vOpened = await _openSealed(pTexts, vText!);
      vItems = vOpened?.$1;
      vPapers = vOpened?.$2;
      if (vItems == null) {
        return;
      }
    } else {
      vItems = importBackup(vText ?? '');
    }
    if (vItems == null) {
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
        content: Text(pTexts.backupRestoreBody(pTexts.itemsCount(vRestored.length))),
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
            Text(vTexts.backupIntro),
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
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('backup-sealed'),
              onPressed: () => _shareSealed(vTexts),
              child: Text(vTexts.backupEncrypt),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: () => _copyCsv(vTexts), child: Text(vTexts.csvCopy)),
            TextButton(onPressed: () => _shareIcs(vTexts), child: Text(vTexts.icsButton)),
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

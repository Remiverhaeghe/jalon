import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/agenda.dart';
import '../logic/backup.dart';
import '../logic/csv.dart';
import '../logic/ics.dart';
import '../state/items_controller.dart';
import '../storage/file_sharer.dart';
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
  });

  final ItemsController items;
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

  Future<void> _restore(AppLocalizations pTexts, {bool pFromFile = false}) async {
    final vText = pFromFile ? await widget.pickFile() : await widget.clipboard.read();
    if (vText == null && pFromFile) {
      return;
    }
    final vItems = importBackup(vText ?? '');
    if (vItems == null) {
      setState(() => _message = pTexts.backupInvalid);

      return;
    }
    if (!mounted) {
      return;
    }
    final vSure = await showDialog<bool>(
      context: context,
      builder: (pDialogContext) => AlertDialog(
        title: Text(pTexts.backupRestoreTitle),
        content: Text(pTexts.backupRestoreBody(pTexts.itemsCount(vItems.length))),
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
      await widget.items.replaceAll(vItems);
      setState(() => _message = pTexts.backupRestored(pTexts.itemsCount(vItems.length)));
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

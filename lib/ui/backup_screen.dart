import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/backup.dart';
import '../logic/csv.dart';
import '../state/items_controller.dart';
import '../storage/text_clipboard.dart';

/// Sauvegarde et restauration par le presse-papiers : aucun réseau, aucune autorisation. On colle
/// la sauvegarde dans une note, et on la recopie pour restaurer.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key, required this.items, this.clipboard = const SystemClipboard()});

  final ItemsController items;
  final TextClipboard clipboard;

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

  Future<void> _restore(AppLocalizations pTexts) async {
    final vItems = importBackup(await widget.clipboard.read() ?? '');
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
            TextButton(onPressed: () => _copyCsv(vTexts), child: Text(vTexts.csvCopy)),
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

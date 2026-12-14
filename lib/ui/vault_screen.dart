import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/vault.dart';
import '../state/settings_controller.dart';
import '../storage/text_clipboard.dart';

/// Coffre d'identifiants : numéros de sécurité sociale, de dossier MDPH, de mutuelle ou de contrat,
/// cachés à l'écran et copiables d'un geste. Ils restent dans les réglages du téléphone, derrière
/// le code de l'appli, et partent dans la sauvegarde chiffrée.
class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key, required this.settings, this.clipboard = const SystemClipboard()});

  final SettingsController settings;
  final TextClipboard clipboard;

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  final _shown = <String>{};

  Future<void> _edit([VaultEntry? pEntry]) async {
    final vTexts = AppLocalizations.of(context);
    final vLabel = TextEditingController(text: pEntry?.label ?? '');
    final vValue = TextEditingController(text: pEntry?.value ?? '');
    final vSaved = await showDialog<bool>(
      context: context,
      builder: (pContext) => AlertDialog(
        title: Text(vTexts.vaultAdd),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('vault-label'),
              controller: vLabel,
              decoration: InputDecoration(labelText: vTexts.vaultLabel),
            ),
            TextField(
              key: const Key('vault-value'),
              controller: vValue,
              decoration: InputDecoration(labelText: vTexts.vaultValue),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(pContext).pop(false),
            child: Text(vTexts.cancel),
          ),
          FilledButton(
            key: const Key('vault-save'),
            onPressed: () => Navigator.of(pContext).pop(true),
            child: Text(vTexts.save),
          ),
        ],
      ),
    );
    final vLabelText = vLabel.text.trim();
    final vValueText = vValue.text.trim();
    vLabel.dispose();
    vValue.dispose();
    if ((vSaved ?? false) && vLabelText.isNotEmpty && vValueText.isNotEmpty) {
      await widget.settings.setVaultEntry(
        VaultEntry(
          id: pEntry?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
          label: vLabelText,
          value: vValueText,
        ),
      );
    }
  }

  Future<void> _copy(VaultEntry pEntry) async {
    final vTexts = AppLocalizations.of(context);
    final vMessenger = ScaffoldMessenger.of(context);
    await widget.clipboard.write(pEntry.value);
    vMessenger.showSnackBar(SnackBar(content: Text(vTexts.vaultCopied)));
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.vaultTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('vault-add'),
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: Text(vTexts.vaultAdd),
      ),
      body: ListenableBuilder(
        listenable: widget.settings,
        builder: (pBuilder, _) {
          final vEntries = widget.settings.vault;

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
            children: [
              Padding(padding: const EdgeInsets.all(8), child: Text(vTexts.vaultHint)),
              if (vEntries.isEmpty)
                Padding(padding: const EdgeInsets.all(16), child: Text(vTexts.vaultEmpty)),
              for (final vEntry in vEntries)
                ListTile(
                  key: Key('vault-${vEntry.id}'),
                  title: Text(vEntry.label),
                  subtitle: Text(
                    _shown.contains(vEntry.id) ? vEntry.value : maskValue(vEntry.value),
                  ),
                  onTap: () => _edit(vEntry),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: Key('vault-show-${vEntry.id}'),
                        tooltip: vTexts.vaultShow,
                        icon: Icon(
                          _shown.contains(vEntry.id) ? Icons.visibility_off : Icons.visibility,
                        ),
                        onPressed: () => setState(() {
                          if (!_shown.remove(vEntry.id)) {
                            _shown.add(vEntry.id);
                          }
                        }),
                      ),
                      IconButton(
                        key: Key('vault-copy-${vEntry.id}'),
                        tooltip: vTexts.vaultCopy,
                        icon: const Icon(Icons.copy),
                        onPressed: () => _copy(vEntry),
                      ),
                      IconButton(
                        key: Key('vault-delete-${vEntry.id}'),
                        tooltip: vTexts.deleteItem,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => widget.settings.removeVaultEntry(vEntry.id),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

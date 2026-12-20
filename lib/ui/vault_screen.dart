import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/profiles.dart';
import '../logic/vault.dart';
import '../state/settings_controller.dart';
import '../storage/text_clipboard.dart';
import 'borne_mark.dart';
import 'expandable_text.dart';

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
    final vResult = await showDialog<({String label, String value})>(
      context: context,
      builder: (pContext) => _VaultForm(entry: pEntry),
    );
    if (vResult != null && vResult.label.isNotEmpty && vResult.value.isNotEmpty) {
      await widget.settings.setVaultEntry(
        VaultEntry(
          id: pEntry?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
          label: vResult.label,
          value: vResult.value,
          ownerId: pEntry?.ownerId ?? ownerForNew(widget.settings.profileView),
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
          final vEntries = inView(
            widget.settings.vault,
            widget.settings.profileView,
            (pEntry) => pEntry.ownerId,
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
            children: [
              Padding(padding: const EdgeInsets.all(8), child: ExpandableText(vTexts.vaultHint)),
              if (vEntries.isEmpty)
                EmptyNote(
                  text: vTexts.vaultEmpty,
                  icon: Icons.key_outlined,
                  family: DueFamily.warranty,
                ),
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

/// Boîte de saisie d'un numéro : elle garde ses champs et les libère avec sa propre fermeture.
class _VaultForm extends StatefulWidget {
  const _VaultForm({this.entry});

  final VaultEntry? entry;

  @override
  State<_VaultForm> createState() => _VaultFormState();
}

class _VaultFormState extends State<_VaultForm> {
  late final _label = TextEditingController(text: widget.entry?.label ?? '');
  late final _value = TextEditingController(text: widget.entry?.value ?? '');

  @override
  void dispose() {
    _label.dispose();
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.vaultAdd),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('vault-label'),
            controller: _label,
            decoration: InputDecoration(labelText: vTexts.vaultLabel),
          ),
          TextField(
            key: const Key('vault-value'),
            controller: _value,
            decoration: InputDecoration(labelText: vTexts.vaultValue),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('vault-save'),
          onPressed: () =>
              Navigator.of(pContext).pop((label: _label.text.trim(), value: _value.text.trim())),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';

/// Demande de confirmer « Tout effacer » : il faut écrire le mot demandé, pour qu'un toucher
/// distrait n'efface rien. Vrai quand l'utilisateur a confirmé.
Future<bool> confirmEraseAll(BuildContext pContext) async =>
    await showDialog<bool>(context: pContext, builder: (_) => const _EraseDialog()) ?? false;

class _EraseDialog extends StatefulWidget {
  const _EraseDialog();

  @override
  State<_EraseDialog> createState() => _EraseDialogState();
}

class _EraseDialogState extends State<_EraseDialog> {
  final _word = TextEditingController();

  @override
  void dispose() {
    _word.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vReady = _word.text.trim().toUpperCase() == vTexts.eraseWord;

    return AlertDialog(
      title: Text(vTexts.eraseTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(vTexts.eraseBody),
            const SizedBox(height: 12),
            TextField(
              key: const Key('erase-word'),
              controller: _word,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(labelText: vTexts.eraseTypeWord(vTexts.eraseWord)),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('erase-cancel'),
          onPressed: () => Navigator.pop(pContext, false),
          child: Text(vTexts.cancel),
        ),
        FilledButton(
          key: const Key('erase-confirm'),
          style: FilledButton.styleFrom(backgroundColor: Theme.of(pContext).colorScheme.error),
          onPressed: vReady ? () => Navigator.pop(pContext, true) : null,
          child: Text(vTexts.eraseTitle),
        ),
      ],
    );
  }
}

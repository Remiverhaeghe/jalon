import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';

/// Demande la phrase secrète d'un relevé chiffré ; rend null quand on ferme sans valider.
Future<String?> askPassphrase(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required bool pCreating,
}) async {
  final vField = TextEditingController();
  final vText = await showDialog<String>(
    context: pContext,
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

  return vText;
}

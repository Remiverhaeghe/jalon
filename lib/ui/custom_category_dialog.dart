import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/custom_categories.dart';
import '../logic/money.dart';
import '../logic/statement_categories.dart';
import '../state/settings_controller.dart';

/// Crée ou modifie la famille de dépenses de la place [pSlot] : un nom et des mots du libellé.
/// Un nom vidé la supprime. Rend vrai quand une famille est enregistrée.
Future<bool> askCustomCategory(
  BuildContext pContext,
  SettingsController pSettings,
  StatementCategory pSlot,
) async {
  final vTexts = AppLocalizations.of(pContext);
  CustomCategory? vCurrent;
  for (final vCategory in pSettings.customCategories) {
    if (vCategory.slot == pSlot) {
      vCurrent = vCategory;
    }
  }
  final vName = TextEditingController(text: vCurrent?.name ?? '');
  final vWords = TextEditingController(text: vCurrent?.words.join(', ') ?? '');
  final vLimit = pSettings.statementBudgets[pSlot];
  final vBudget = TextEditingController(
    text: vLimit == null ? '' : (vLimit / 100).toStringAsFixed(vLimit % 100 == 0 ? 0 : 2),
  );
  final vAction = await showDialog<String>(
    context: pContext,
    builder: (pDialog) => AlertDialog(
      title: Text(vCurrent == null ? vTexts.customCategoryNew : vTexts.customCategoryEdit),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('custom-category-name'),
            controller: vName,
            decoration: InputDecoration(labelText: vTexts.customCategoryName),
          ),
          TextField(
            key: const Key('custom-category-words'),
            controller: vWords,
            decoration: InputDecoration(
              labelText: vTexts.customCategoryWords,
              helperText: vTexts.customCategoryWordsHint,
            ),
          ),
          TextField(
            key: const Key('custom-category-budget'),
            controller: vBudget,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: vTexts.customCategoryBudget),
          ),
        ],
      ),
      actions: [
        if (vCurrent != null)
          TextButton(
            key: const Key('custom-category-delete'),
            onPressed: () => Navigator.of(pDialog).pop('delete'),
            child: Text(vTexts.customCategoryDelete),
          ),
        TextButton(onPressed: () => Navigator.of(pDialog).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('custom-category-save'),
          onPressed: () => Navigator.of(pDialog).pop('save'),
          child: Text(vTexts.save),
        ),
      ],
    ),
  );
  final vNewName = vName.text.trim();
  final vNewWords = parseCategoryWords(vWords.text);
  final vNewBudget = parseCents(vBudget.text);
  // Pas de dispose ici : le dialogue se redessine encore pendant sa fermeture
  if (vAction == 'delete') {
    await pSettings.setCustomCategory(pSlot, null);

    return false;
  }
  if (vAction != 'save' || vNewName.isEmpty) {
    return false;
  }
  await pSettings.setCustomCategory(
    pSlot,
    CustomCategory(slot: pSlot, name: vNewName, words: vNewWords),
  );
  await pSettings.setStatementBudget(pSlot, vNewBudget);

  return true;
}

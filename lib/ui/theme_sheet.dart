import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../state/settings_controller.dart';

/// Feuille du choix du thème : celui du téléphone, clair ou sombre.
Future<void> showThemeSheet(BuildContext pContext, SettingsController pSettings) {
  final vTexts = AppLocalizations.of(pContext);
  final vLabels = {
    ThemeMode.system: vTexts.themeSystem,
    ThemeMode.light: vTexts.themeLight,
    ThemeMode.dark: vTexts.themeDark,
  };

  return showModalBottomSheet<void>(
    context: pContext,
    builder: (pSheetContext) => SafeArea(
      child: ListenableBuilder(
        listenable: pSettings,
        builder: (pBuilderContext, _) => RadioGroup<ThemeMode>(
          groupValue: pSettings.themeMode,
          onChanged: (pMode) {
            if (pMode != null) {
              pSettings.setThemeMode(pMode);
            }
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  vTexts.themeTitle,
                  style: Theme.of(pSheetContext).textTheme.titleMedium,
                ),
              ),
              for (final vEntry in vLabels.entries)
                RadioListTile<ThemeMode>(value: vEntry.key, title: Text(vEntry.value)),
            ],
          ),
        ),
      ),
    ),
  );
}
